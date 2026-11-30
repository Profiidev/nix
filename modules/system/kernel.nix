{ pkgs, lib, ... }:

{
  # shortcut: nixpkgs virtualbox-host module calls `.override { virtualbox }`, but the kernel module now takes `virtualboxHardened`; drop once upstream fixes the module
  boot.kernelPackages = pkgs.linuxPackages_latest.extend (
    _: prev: {
      virtualbox = lib.makeOverridable (
        { virtualbox }: prev.virtualbox.override { virtualboxHardened = virtualbox; }
      ) { virtualbox = pkgs.virtualboxHardened; };
    }
  );

  services.logind.settings.Login = {
    HandleLidSwitch = lib.mkDefault "suspend";
    HandleLidSwitchDocked = lib.mkDefault "ignore";
    HandleLidSwitchExternalPower = lib.mkDefault "suspend";
  };

  boot = {
    consoleLogLevel = 3;
    initrd = {
      systemd.tpm2.enable = true;
    };
    kernelParams = [
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
    ];
  };
}
