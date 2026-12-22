{
  description = "The prebuilt Blood compiler and its agent skill";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "aarch64-darwin";
      pkgs = nixpkgs.legacyPackages.${system};

      blood = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
        pname = "blood";
        version = "0.0.19";

        src = pkgs.fetchurl {
          url = "https://github.com/anomalyco/blood/releases/download/v${finalAttrs.version}/blood-${finalAttrs.version}-macos-arm64.tar.gz";
          # From SHA256SUMS.txt in the same release.
          sha256 = "7cbb55dae59d7224e2d1fb1c6a204a4d360105c258f7a8a0e463637ced922128";
        };

        sourceRoot = ".";
        dontConfigure = true;
        dontBuild = true;
        # std-store only works with the exact blood binary it was released with,
        # so nothing may strip or re-sign it.
        dontFixup = true;

        # blood looks for std-store next to its own binary.
        installPhase = ''
          runHook preInstall
          mkdir -p $out/lib/blood $out/bin
          cp -R blood blood-dev std-store share $out/lib/blood/
          ln -s ../lib/blood/blood ../lib/blood/blood-dev $out/bin/
          runHook postInstall
        '';
      });
    in
    {
      packages.${system}.default = blood;

      # Blood links with Clang from the Xcode Command Line Tools, so the shell
      # has no Nix compiler and doesn't point at the Nix SDK.
      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = [ blood ];
        shellHook = ''
          unset SDKROOT DEVELOPER_DIR

          # Give coding agents the skill of this exact Blood version.
          if root=$(git rev-parse --show-toplevel 2>/dev/null); then
            mkdir -p "$root/.agents/skills"
            ln -sfn ${blood}/lib/blood/share/skill "$root/.agents/skills/blood"
          fi
          unset root
        '';
      };
    };
}
