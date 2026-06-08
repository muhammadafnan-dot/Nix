{ pkgs, ... }:
{
  # Required identity fields:
  home.username = "muhammadafnan";
  home.homeDirectory = "/Users/muhammadafnan";

  # Pins default behaviors to a release. Don't bump casually. If HM errors
  # asking for a different value, use the one it suggests.
  home.stateVersion = "24.05";

  # Declarative dotfile: generates ~/.config/git/config from this.
     programs.git = {
    enable = true;
    settings.user.name = "Muhammad Afnan";
    settings.user.email = "muhammad.afnan@heyjobs.de";
    settings.init.defaultBranch = "main";   # NEW — changes the generated file
  };

    home.packages = [
    pkgs.ripgrep
    pkgs.bat
    pkgs.fzf

    # A `rebuild` command = the full darwin-rebuild line, callable from anywhere.
    (pkgs.writeShellScriptBin "rebuild" ''
      exec sudo /run/current-system/sw/bin/darwin-rebuild switch \
        --flake "$HOME/workspace/nix/config#MacBookPro" "$@"
    '')
  ];



  # Lets you run `home-manager` itself after the first activation.
  programs.home-manager.enable = true;
}
