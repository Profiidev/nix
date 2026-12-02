{
  inputs,
  self,
  pkgs,
  config,
  ...
}:

{
  imports = with self.modules; [
    inputs.nixos-wsl.nixosModules.default

    ./hardware-config.nix
    ../../spec.nix

    system.font
    system.general
    system.kernel
    system.locale
    system.sops

    services.core.keyring
    services.network.sshd
    services.media.media
    services.coding.docker

    apps.nix
    apps.libs
    apps.tools.cli
    apps.tools.terminal
    apps.coding.cli_tools
    apps.coding.docker
    apps.coding.lang

    ../../profiles/general.nix
  ];

  environment.systemPackages = with pkgs; [
    zed-editor
    netcat
  ];

  networking.proxy = inputs.nix-secrets.wsl.proxy;

  networking.hostName = config.hostSpec.hostname;

  hostSpec = {
    hostname = "nixos";
    users = [
      inputs.nix-secrets.users.nixos
      {
        username = "root";
        secrets_user = "root";
      }
    ];
  };
}
