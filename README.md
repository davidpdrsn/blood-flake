# blood-flake

The prebuilt [Blood](https://blood-lang.org/) compiler as a Nix derivation.

It comes with a dev shell that has the compiler and links the agent skill of the same Blood version to `.agents/skills/blood`.

It supports:

- Macs with Apple silicon. They need the Xcode Command Line Tools.
- x86-64 Linux with an Intel Haswell or AMD Zen CPU or newer. The dev shell brings Clang and lld. NixOS also needs `programs.nix-ld.enable = true`, because Blood's standard library refuses a patched compiler.

## Use it in a project

Add these to the project's `.gitignore`:

```
.agents/skills/blood
.blood/
.direnv/
```

### Without a flake

Put this in `.envrc`, then run `direnv allow`:

```
use flake "github:davidpdrsn/blood-flake"
```

### In the project's own flake

`inputsFrom` brings both Blood and the skill:

```nix
{
  inputs.blood.url = "github:davidpdrsn/blood-flake";

  outputs =
    { blood, ... }:
    let
      system = "aarch64-darwin"; # or "x86_64-linux"
      pkgs = blood.inputs.nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShellNoCC {
        inputsFrom = [ blood.devShells.${system}.default ];
        packages = [ pkgs.just ];
      };
    };
}
```

`nix flake update blood` gets the newest version from this repo. The compiler alone is `blood.packages.${system}.default`.

## Update Blood

This flake is updated daily to the latest Blood release.

To update it by hand, change `version` and each `sha256` in `flake.nix`. The hashes are in `SHA256SUMS.txt` of the [release](https://github.com/anomalyco/blood/releases).

## License

The flake is under the [MIT license](LICENSE). Blood itself has its own license.
