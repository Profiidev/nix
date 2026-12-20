{ pkgs, lib, ... }:

{
  services.btrfs.autoScrub = {
    enable = true;
    interval = "weekly";
  };

  # Cap scrub throughput so it doesn't saturate the disk; ionice idle is ignored by the `none` scheduler.
  # --limit is per device and reset when the scrub ends.
  systemd.services."btrfs-scrub@".serviceConfig.ExecStart =
    lib.mkForce "${pkgs.btrfs-progs}/bin/btrfs scrub start -B --limit 150M %f";

  environment.systemPackages = with pkgs; [
    btrfs-assistant
  ];
}
