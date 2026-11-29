{
  config,
  lib,
  pkgs,
  modulesPath,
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
    "sg"
  ];
  boot.extraModulePackages = [ ];
  hardware.cpu.intel.updateMicrocode = true;

  # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
  # (the default) this is the recommended approach. When using systemd-networkd it's
  # still possible to use this option, but it's recommended to use it in conjunction
  # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
  networking.useDHCP = lib.mkDefault true;
  # networking.interfaces.enp1s0.useDHCP = lib.mkDefault true;
  networking.interfaces.enp6s0.wakeOnLan.enable = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  fileSystems = {
    "/mnt/windows" = {
      device = "/dev/disk/by-id/nvme-KINGSTON_SKC2500M81000G_50026B768523BA97-part3";
      fsType = "ntfs";
      mountPoint = "/mnt/windows";
      options = [
        "nofail"
        "noauto"
        "x-systemd.automount"
        "x-systemd.idle-timeout=60"
        "x-systemd.device-timeout=5s"
      ];
    };
  };

  hostSpec.hyprlandMonitorConfig = builtins.readFile ./monitors.lua;
  hostSpec.umbrielMonitorConfig = builtins.readFile ./monitors.toml;

  services.corona-greeter = {
    settings.monitor = "DP-1";
    outputs = {
      DP-1.position = "0,0";
      HDMI-A-1.position = "2560,0";
    };
  };

  services.tailscale = {
    useRoutingFeatures = "both";
    # 192.168.178.0/24 minus this host (.22), so LAN clients reach it directly
    extraSetFlags = [
      "--advertise-routes=192.168.178.0/28,192.168.178.16/30,192.168.178.20/31,192.168.178.23/32,192.168.178.24/29,192.168.178.32/27,192.168.178.64/26,192.168.178.128/25"
    ];
  };
}
