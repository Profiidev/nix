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

  # Root is mounted with discard=async, so a periodic full trim is redundant. On this Phison
  # DRAM-less drive a full fstrim keeps a discard in flight for ~1h and stalls all other I/O;
  # it also collided with the weekly scrub, since both persistent timers catch up at boot/resume.
  # Drive-specific: with a DRAM drive whose firmware handles discards well (check trim latency
  # in reviews), this can be removed to get the weekly fstrim back; stagger it from the scrub.
  # Until then, run `sudo fstrim -v /` manually every few months or after large deletes.
  services.fstrim.enable = false;

  environment.systemPackages = with pkgs; [
    btrfs-assistant
  ];
}
