{
  description = "Ladybird 2026.48.1, built from the release tag with Nix";

  # Pinned to the nixos-unstable channel revision of 2026-11-30. Every
  # dependency below is already built and cached by Hydra, so CI only
  # compiles Ladybird itself (plus the skia/mimalloc overrides nixpkgs ships).
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/e713fda5ec9fad59317d86214b1ee646a11896ea";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      lib = pkgs.lib;

      version = "2026.48.1";

      src = pkgs.fetchFromGitHub {
        owner = "LadybirdBrowser";
        repo = "ladybird";
        tag = version;
        hash = "sha256-dGBk6gt47yAbEIoxzpbEn3+XN2uT8/rRHicQQCDntqo=";
      };

      # 2026.48.1 added a dependency on the header-only math functions of LLVM
      # libc, at the exact commit upstream's vcpkg port pins. This reproduces
      # that port: same commit, same SHA-512, same header layout under
      # include/llvm-libc/. See Meta/CMake/vcpkg/overlay-ports/llvm-libc/.
      llvmLibcRev = "e54169423e7ee5d8b41c2f1b6f7a59000c901ee0";
      llvm-libc-headers = pkgs.stdenvNoCC.mkDerivation {
        pname = "llvm-libc-headers";
        version = llvmLibcRev;

        src = pkgs.fetchurl {
          url = "https://github.com/llvm/llvm-project/archive/${llvmLibcRev}.tar.gz";
          hash = "sha512-4ab7f1f2c49a661148b38414c16d3600467f43a295ab0383358098eb2434dd0c21ea202da25bcd466d3b8f1b397527dd7793f4a7025f79388492fee291947bed";
        };

        dontConfigure = true;
        dontBuild = true;

        installPhase = ''
          runHook preInstall
          tar -xzf "$src" --strip-components=2 "llvm-project-${llvmLibcRev}/libc"
          for dir in hdr include shared src/__support src/string/memory_utils; do
            find "$dir" -type f -name '*.h' -print0 \
              | while IFS= read -r -d "" f; do
                  install -Dm644 "$f" "$out/include/llvm-libc/$f"
                done
          done
          install -Dm644 LICENSE.TXT "$out/share/licenses/llvm-libc-headers/LICENSE.TXT"
          runHook postInstall
        '';

        meta = {
          description = "Header-only math functions of LLVM libc, at the commit Ladybird 2026.48.1 pins";
          homepage = "https://libc.llvm.org/";
          license = lib.licenses.asl20; # with LLVM exception
          platforms = lib.platforms.all;
        };
      };
    in
    {
      packages.${system} = {
        default = self.packages.${system}.ladybird;

        ladybird = pkgs.ladybird.overrideAttrs (old: {
          inherit version src;

          cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
            inherit src;
            hash = "sha256-v8/n/wo1gOy9e3qBtbdrYdgiW8FOPPz1xoIpBxB4s7E=";
          };

          # Upstream dropped libxml2 and libtommath in this release and added
          # llvm-libc. Keep everything else nixpkgs provides.
          buildInputs =
            (builtins.filter
              (p: !(builtins.elem (p.pname or "") [ "libxml2" "libtommath" ]))
              old.buildInputs)
            ++ [ llvm-libc-headers ];

          # nixpkgs' postPatch targets the 2026-11-01 snapshot. This is the same
          # script updated for the 2026.48.1 tree, verified against it. The one
          # structural change: ResourceFiles.cmake no longer looks for pdf.js in
          # a vcpkg tree, so instead of patching it we point upstream's new
          # FindPDFJS.cmake at the patched distribution via PDFJS_DIR below.
          postPatch = ''
            sed -i '/iconutil/d' UI/CMakeLists.txt

            # New Rust releases can deprecate APIs used by this snapshot.
            substituteInPlace Meta/CMake/rust_crate.cmake \
              --replace-fail 'set(RUSTC_TARGET_FLAGS -Dwarnings ' 'set(RUSTC_TARGET_FLAGS '

            # Upstream suffixes its reduced FFmpeg build; use nixpkgs' FFmpeg,
            # which already provides the additional decoders.
            substituteInPlace Meta/CMake/check_for_dependencies.cmake \
              --replace-fail libavcodec-ladybird libavcodec \
              --replace-fail libavutil-ladybird libavutil \
              --replace-fail libswresample-ladybird libswresample

            perl -0pi -e \
              's/find_package\(ICU 78\.[0-9]+ EXACT REQUIRED COMPONENTS data i18n uc\)/find_package(ICU ${pkgs.icu78.version} EXACT REQUIRED COMPONENTS data i18n uc)/ or die "ICU dependency not found\n"' \
              Meta/CMake/check_for_dependencies.cmake

            # Install the same PDF viewer assets and integration patch as the
            # vcpkg build (nixpkgs' pdfjs 6.5.438 is the version this release
            # pins; the patch applies cleanly to it).
            cp -r ${pkgs.pdfjs}/share/pdf.js pdfjs
            chmod -R u+w pdfjs
            patch -d pdfjs -p1 < Meta/CMake/vcpkg/overlay-ports/pdfjs/0001-ladybird-embed.patch

            # Don't set absolute paths in RPATH.
            substituteInPlace Meta/CMake/lagom_install_options.cmake \
              --replace-fail "\''${CMAKE_INSTALL_BINDIR}" "bin" \
              --replace-fail "\''${CMAKE_INSTALL_LIBDIR}" "lib"
          '';

          preConfigure = old.preConfigure + ''
            cmakeFlagsArray+=("-DPDFJS_DIR=$PWD/pdfjs")
          '';
        });
      };
    };
}
