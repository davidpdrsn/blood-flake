{
  description = "The prebuilt Blood compiler and its agent skill";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;

      version = "0.0.19";

      # The release archive for each system. The hashes are from SHA256SUMS.txt
      # in the same release.
      archives = {
        aarch64-darwin = {
          platform = "macos-arm64";
          sha256 = "7cbb55dae59d7224e2d1fb1c6a204a4d360105c258f7a8a0e463637ced922128";
        };
        x86_64-linux = {
          platform = "linux-x86_64";
          sha256 = "1ed9c1a22f26a5de04901a0cd2ac4e5dc86fc74dc1151231d30cc01f88a1b9c8";
        };
      };

      blood = lib.mapAttrs (
        system: archive:
        nixpkgs.legacyPackages.${system}.stdenvNoCC.mkDerivation {
          pname = "blood";
          inherit version;

          src = nixpkgs.legacyPackages.${system}.fetchurl {
            url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-${archive.platform}.tar.gz";
            inherit (archive) sha256;
          };

          sourceRoot = ".";
          dontConfigure = true;
          dontBuild = true;
          # std-store only works with the exact blood binary it was released with,
          # so nothing may strip, re-sign or patchelf it.
          dontFixup = true;

          # blood looks for std-store next to its own binary.
          installPhase = ''
            runHook preInstall
            mkdir -p $out/lib/blood $out/bin
            cp -R blood blood-dev std-store share $out/lib/blood/
            ln -s ../lib/blood/blood ../lib/blood/blood-dev $out/bin/
            runHook postInstall
          '';
        }
      ) archives;
    in
    {
      packages = lib.mapAttrs (_: default: { inherit default; }) blood;

      devShells = lib.mapAttrs (
        system: blood:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          # What Blood needs to link with Clang. This sits in the shell hook and
          # packages because inputsFrom passes only those on to other shells.
          toolchain =
            {
              # Clang from the Xcode Command Line Tools, so the shell has no Nix
              # compiler and doesn't point at the Nix SDK.
              aarch64-darwin = {
                packages = [ ];
                shellHook = "unset SDKROOT DEVELOPER_DIR";
              };
              # Without BLOOD_CC, Blood picks an unwrapped Clang that can't find
              # glibc. GNU ld can't link Blood's objects, so it needs lld.
              x86_64-linux = {
                packages = [ pkgs.lld ];
                shellHook = "export BLOOD_CC=${pkgs.clang}/bin/clang";
              };
            }
            .${system};
        in
        {
          default = pkgs.mkShellNoCC {
            packages = [ blood ] ++ toolchain.packages;
            shellHook = ''
              ${toolchain.shellHook}

              # Give coding agents the skill of this exact Blood version.
              if root=$(git rev-parse --show-toplevel 2>/dev/null); then
                mkdir -p "$root/.agents/skills"
                ln -sfn ${blood}/lib/blood/share/skill "$root/.agents/skills/blood"
              fi
              unset root
            '';
          };
        }
      ) blood;
    };
}
