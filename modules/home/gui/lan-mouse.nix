{
  lib,
  pkgs,
  config,
  hostSpec,
  ...
}:

let
  # the other machine as seen from each host
  peers = {
    home = {
      hostname = "100.108.113.101";
      position = "left";
      name = "laptop";
      fingerprint = "c4:df:be:cd:db:ed:dc:8d:92:9b:5b:09:0d:8f:da:06:df:b2:22:1d:e4:3d:3c:20:d2:15:7a:f1:24:e5:ec:01";
    };
    laptop = {
      hostname = "100.119.60.4";
      position = "right";
      name = "home";
      fingerprint = "6d:93:7a:dd:ab:95:69:6c:d0:d3:dc:44:30:71:ae:22:cf:63:29:8e:d1:e1:fd:d8:da:ec:06:f6:2e:29:94:14";
    };
  };
  peer = peers.${hostSpec.hostname} or null;
  configFile = "lan-mouse/config.toml";
in
lib.mkIf (peer != null) {
  home.packages = with pkgs; [
    lan-mouse
  ];

  sops.secrets.lan-mouse = {
    mode = "0600";
    path = "${config.xdg.configHome}/lan-mouse/lan-mouse.pem";
  };

  xdg.configFile.${configFile}.text = ''
    [[clients]]
    hostname = "${peer.hostname}"
    ips = []
    position = "${peer.position}"
    activate_on_startup = true

    [authorized_fingerprints]
    "${peer.fingerprint}" = "${peer.name}"
  '';

  systemd.user.services.lan-mouse = {
    Unit = {
      Description = "Lan Mouse";
      After = [
        "graphical-session.target"
        "sops-nix.service"
      ];
      PartOf = [ "graphical-session.target" ];
      X-Restart-Triggers = [ config.xdg.configFile.${configFile}.source ];
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
    Service = with pkgs; {
      ExecStart = "${lan-mouse}/bin/lan-mouse daemon";
      Restart = "always";
      RestartSec = 5;
    };
  };
}
