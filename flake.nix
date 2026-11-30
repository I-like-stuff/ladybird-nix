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

        # Rust dependencies are vendored separately, so they need their own hash.
        cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
          inherit src;
          hash = "sha256-dGBk6gt47yAbEIoxzpbEn3+XN2uT8/rRHicQQCDntqo="; # replace after the next run
        };
      });
    };
}
