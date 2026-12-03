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

    ./cntlm.nix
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

  networking.hostName = config.hostSpec.hostname;

  hostSpec = {
    hostname = "nixos";
    use_local_cache = false;
    users = [
      inputs.nix-secrets.users.nixos
      {
        username = "root";
        secrets_user = "root";
      }
    ];
  };
}
