{
  description = "Demo dev shell: node + python";

  # ONE input: the package collection, pinned to a branch.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  # outputs is a FUNCTION of your inputs, returning an attr set.
  outputs = { self, nixpkgs }:
    let
      system = "aarch64-darwin";                 # your Mac
      pkgs = nixpkgs.legacyPackages.${system};   # ~100k packages for that system
    in {
      # nix develop looks for exactly this path:
      devShells.${system}.default = pkgs.mkShell {
        packages = [
          pkgs.nodejs_22
          pkgs.python312
          pkgs.jq
        ];
        shellHook = ''
          echo "✓ devShell active — node $(node --version), $(python3 --version)"
        '';
      };
    };
}
