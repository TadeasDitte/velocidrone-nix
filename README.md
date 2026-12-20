# velocidrone-nix

NixOS package for [VelociDrone](https://www.velocidrone.com), the FPV drone
racing simulator, built from the official Linux (Debian) PatchKit launcher.

The launcher updates itself and downloads the game into its own folder, so the
package:

- keeps the original `Launcher` and `launcher.dat` in the Nix store,
- copies them to `~/.local/share/velocidrone` on first start (set
  `VELOCIDRONE_HOME` to use another folder),
- runs everything inside an FHS environment (`buildFHSEnv`), so the Unity
  patcher and game it downloads work on NixOS.

## 1. Add the launcher to the Nix store

The launcher can't be downloaded without logging in, so it isn't fetched
automatically. Download the Linux (Debian) launcher from your VelociDrone
account, unpack it, and from that folder run:

```sh
nix-store --add-fixed sha256 Launcher launcher.dat
```

Do this once on every machine. If the hashes no longer match (a new launcher
release), update the `sha256` values in `default.nix`.

## 2. Install

### Try it without installing

```sh
nix run github:TadeasDitte/velocidrone-nix
```

### NixOS flake configuration

```nix
{
  inputs.velocidrone.url = "github:TadeasDitte/velocidrone-nix/main";
  inputs.velocidrone.inputs.nixpkgs.follows = "nixpkgs";

  outputs = { nixpkgs, velocidrone, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./configuration.nix
        {
          environment.systemPackages = [
            velocidrone.packages.x86_64-linux.default
          ];
        }
      ];
    };
  };
}
```

You can also use `velocidrone.overlays.default` and add `pkgs.velocidrone`.
With the overlay, your config has to allow the unfree package
(`nixpkgs.config.allowUnfree = true;`, or an `allowUnfreePredicate` that
allows `velocidrone`, `Launcher` and `launcher.dat`). The
`packages.x86_64-linux.*` outputs need none of that, because this flake sets
the predicate itself.

There is no NixOS module here, so `environment.systemPackages` is the whole
install — unlike a Wine-based package, VelociDrone needs no 32-bit driver set
or raised `nofile` limit. Naming the branch in the URL does not mean you track
it: the input is pinned in your `flake.lock`. Update it deliberately with
`nix flake update velocidrone`, and remember that each machine still needs
`Launcher` and `launcher.dat` added to its store as in step 1.

### Without flakes

```nix
environment.systemPackages = [
  (pkgs.callPackage /path/to/velocidrone-nix/default.nix { })
];
```

## Usage

Start **VelociDrone** from your app menu or run `velocidrone`. The first start
downloads the patcher and the game. Game data, settings and logs are kept in
`~/.local/share/velocidrone`. Delete that folder to start fresh.

## Notes

- Only `x86_64-linux` is supported.
- VelociDrone is proprietary software. This repository has only the Nix
  packaging, not the game or the launcher.
