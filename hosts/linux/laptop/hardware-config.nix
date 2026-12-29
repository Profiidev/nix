{
  lib,
  pkgs,
  modulesPath,
  config,
  ...
}:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    ./disk-config.nix
  ];

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ata_piix"
    "ohci_pci"
    "ehci_pci"
    "nvme"
    "usbhid"
    "ahci"
    "sd_mod"
    "sr_mod"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [
    "kvm-intel"
    "msi-ec"
    "ec-sys"
  ];
  boot.extraModulePackages = with config.boot.kernelPackages; [
    msi-ec
  ];
  boot.resumeDevice = "/dev/disk/by-uuid/1e6ed03a-1bc4-4199-993f-8c23e5d9a0dd";
  boot.kernelParams = [
    "mem_sleep_default=s2idle"
    "acpi_sleep=nonvs"
    "resume_offset=533760"
  ];
  hardware.cpu.intel.updateMicrocode = true;

  # btintel_pcie often fails its suspend/hibernate callback with -EBUSY ("Timeout on alive
  # interrupt for D2 entry"). That aborts the hibernate stage of suspend-then-hibernate,
  # logind re-suspends every 30s with the lid closed, and the battery drains.
  # Unload the driver for the whole sleep cycle instead.
  powerManagement.powerDownCommands = "${pkgs.kmod}/bin/modprobe -r btintel_pcie || true";
  # Reload detached and delayed: right after resume the controller can still be in "lockdown",
  # the probe oopses and modprobe hangs in D state, which would block sleep-actions.service
  # and the whole systemd job queue (and with it every later nixos-rebuild).
  # An FLR right before the probe clears the lockdown state left over from the sleep cycle.
  powerManagement.resumeCommands = "${pkgs.systemd}/bin/systemd-run --no-block ${pkgs.bash}/bin/sh -c 'sleep 5; echo 1 > /sys/bus/pci/devices/0000:00:14.7/reset || true; ${pkgs.kmod}/bin/modprobe btintel_pcie'";

  # MSI's BIOS bootloader rejects Intel's generic ish_ptl.bin, so ship MSI's ISH firmware
  # under the vendor-specific name (standard CRC32 of sys_vendor) the kernel tries first.
  # Without it there are no ISH sensors and no tablet mode.
  hardware.firmware = lib.optional (builtins.pathExists ./ish_msi.bin) (
    pkgs.runCommand "msi-ish-fw" { } ''
      install -Dm444 ${./ish_msi.bin} $out/lib/firmware/intel/ish/ish_ptl_fb1c3c07.bin
    ''
  );
  boot.lanzaboote.measuredBoot.enable = true;

  # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
  # (the default) this is the recommended approach. When using systemd-networkd it's
  # still possible to use this option, but it's recommended to use it in conjunction
  # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
  networking.useDHCP = lib.mkDefault true;
  # networking.interfaces.enp1s0.useDHCP = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  hostSpec.hyprlandMonitorConfig = builtins.readFile ./monitors.lua;

  hostSpec.umbrielMonitorConfig = builtins.readFile ./monitors.toml;

  # Clamshell mode for Umbriel (called from [events] in monitors.toml): turn off
  # the internal panel on lid close only while another output is enabled.
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "umbriel-lid-close" ''
      if umbriel outputs --json \
        | ${pkgs.jq}/bin/jq -e '(.ok.outputs? // .outputs) | any(.name != "eDP-1" and .enabled)' >/dev/null; then
        umbriel msg output-disable eDP-1
      fi
    '')
  ];

  hostSpec.hyprlandHiDpiFix = true;

  services.corona-greeter.settings.monitor = "eDP-1";

  # home advertises 192.168.178.0/24 via Tailscale; on the home LAN, prefer the
  # direct route so replies don't go out tailscale0. suppress_prefixlength 0 skips
  # the default route, so away from home the subnet route still applies.
  systemd.services.lan-bypass-tailscale = {
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.iproute2}/bin/ip rule add to 192.168.178.0/24 lookup main suppress_prefixlength 0 priority 5200";
      ExecStop = "${pkgs.iproute2}/bin/ip rule del to 192.168.178.0/24 lookup main suppress_prefixlength 0 priority 5200";
    };
  };
}
