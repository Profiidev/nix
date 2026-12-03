{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  sops.secrets.cntlm-pass = { };

  sops.templates."cntlm.conf" = {
    owner = "cntlm";
    restartUnits = [ "cntlm.service" ];
    content = ''
      ${inputs.nix-secrets.wsl.cntlm}
      PassNTLMv2  ${config.sops.placeholder.cntlm-pass}
    '';
  };

  networking.proxy = {
    #default = "http://localhost:3128";
    default = inputs.nix-secrets.wsl.proxy.default;
    noProxy = inputs.nix-secrets.wsl.proxy.noProxy;
  };

  networking.firewall = {
    trustedInterfaces = [ "loopback0" ];
    allowedTCPPorts = [ 3128 ]; # only needed for access via the WSL IP (eth0)
    checkReversePath = "loose"; # or false, if it still drops
  };

  services.cntlm = {
    enable = true;
    # required by the module, unused because ExecStart is overridden
    username = "unused";
    domain = "unused";
    proxy = [ "unused" ];
  };

  users.users.cntlm.group = "cntlm";
  users.groups.cntlm = { };

  systemd.services.cntlm.serviceConfig.ExecStart = lib.mkForce "${pkgs.cntlm}/bin/cntlm -U cntlm -c ${
    config.sops.templates."cntlm.conf".path
  } -v -f";
}
