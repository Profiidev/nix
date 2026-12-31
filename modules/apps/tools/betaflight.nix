{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.betaflight-app ];
  services.udev.packages = [ pkgs.betaflight-app ];
}
