{
  description = "Ladybird 2026.48.1 built from the release tag";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      src = pkgs.fetchFromGitHub {
        owner = "LadybirdBrowser";
        repo = "ladybird";
        tag = "2026.48.1";
        hash = "sha256-dGBk6gt47yAbEIoxzpbEn3+XN2uT8/rRHicQQCDntqo=";
      };
    in
    {
      packages.${system}.default = pkgs.ladybird.overrideAttrs (old: {
        version = "2026.48.1";
        inherit src;

        cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
          inherit src;
          hash = "sha256-v8/n/wo1gOy9e3qBtbdrYdgiW8FOPPz1xoIpBxB4s7E=";
        };
      });
    };
}
