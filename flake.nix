{
  description = "Ladybird 2026.48.1 built from the release tag";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system}.default = pkgs.ladybird.overrideAttrs (_: {
        version = "2026.48.1";
        src = pkgs.fetchFromGitHub {
          owner = "LadybirdBrowser";
          repo = "ladybird";
          tag = "2026.48.1";
          hash = pkgs.lib.fakeHash; # replace after the first run
        };
      });
    };
}
