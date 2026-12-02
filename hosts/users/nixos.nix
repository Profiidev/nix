{ self, ... }:

# wsl user
let
  settings = builtins.readFile ../../assets/other/zed.json;
in
{
  programs.zed-editor = {
    enable = true;
    userSettings = (builtins.fromJSON settings);
    installRemoteServer = true;
  };

  imports = with self.modules; [
    home.sops

    home.tools.terminal

    home.coding.git
    home.coding.nvim

    home.cli.fastfetch
    home.cli.fish
    home.cli.shell
    home.cli.ssh
    home.cli.starship
    home.cli.zoxide
  ];
}
