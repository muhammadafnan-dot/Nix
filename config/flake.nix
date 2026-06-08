{
  description = "My machine: home-manager + nix-darwin";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-darwin.url = "github:nix-darwin/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
  };

   outputs = { self, nixpkgs, home-manager, nix-darwin }:
    {
      darwinConfigurations."MacBookPro" = nix-darwin.lib.darwinSystem {
        modules = [
          ./darwin.nix

          # Pull home-manager in as a darwin module:
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;        # HM uses the system's nixpkgs
            home-manager.useUserPackages = true;      # user pkgs into the system profile
            home-manager.backupFileExtension = "backup";
            home-manager.users.muhammadafnan = import ./home.nix;
          }
        ];
      };
    };

}
