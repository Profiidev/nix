{
  pkgs,
  isLinux,
  lib,
  ...
}:

{
  environment.systemPackages =
    with pkgs;
    [
      filezilla
      xkill
      zathura
      rpi-imager
      rustdesk-flutter
    ]
    ++ lib.optionals isLinux [
      wl-clipboard
      disktree
    ];
}
