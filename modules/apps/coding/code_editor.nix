{ pkgs, isLinux, ... }:

{
  environment.systemPackages =
    with pkgs;
    [
      jetbrains-toolbox
      zed-editor
      rea # reverse-engineering CLI + MCP server, used with Ghidra
    ]
    ++ (
      if isLinux then
        [
          android-studio
        ]
      else
        [ ]
    );

  programs.ghidra = {
    enable = true;
    gdb = true;
  };
}
