{ pkgs, lib, ... }:

{
  environment.systemPackages = with pkgs; [
    # Discord 1.0.171 dropped the legacy module loader; point it at the Nix-shipped modules.
    # shortcut: remove once nixpkgs fixes "Cannot find module 'discord_desktop_core'" upstream.
    (discord.override {
      unwrappedDiscord = discord.unwrappedDiscord.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          bi=$out/opt/Discord/resources/build_info.json
          ${lib.getExe jq} --arg m "$out/opt/Discord/modules" \
            '. + {disableUpdater: true, localModulesRoot: $m}' $bi > $bi.new
          mv $bi.new $bi
        '';
      });
    })
    fluxer-canary-bin
    teamspeak6-client
    spotify
  ];
}
