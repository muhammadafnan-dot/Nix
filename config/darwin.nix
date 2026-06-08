{ pkgs, ... }:
{
  nix.enable = false;
  nixpkgs.hostPlatform = "aarch64-darwin";
  system.primaryUser = "muhammadafnan";
  system.stateVersion = 5;
  programs.zsh.enable = true;
  # Declare the user so home-manager's darwin integration can find the home dir:
  users.users.muhammadafnan = {
    name = "muhammadafnan";
    home = "/Users/muhammadafnan";
  };

  environment.systemPackages = [ pkgs.coreutils ];

  system.defaults = {
    NSGlobalDomain.KeyRepeat = 2;
    NSGlobalDomain.InitialKeyRepeat = 15;
    dock.autohide = true;
    dock.mru-spaces = false;
    finder.AppleShowAllExtensions = true;
  };

  homebrew = {
    enable = true;
    onActivation.cleanup = "none";
    onActivation.autoUpdate = false;
    casks = [ "iterm2" "visual-studio-code" ];
  };
}
