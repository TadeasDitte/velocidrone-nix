{
  description = "VelociDrone FPV simulator (PatchKit launcher) for NixOS";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate =
          pkg: builtins.elem (nixpkgs.lib.getName pkg) [ "velocidrone" "Launcher" "launcher.dat" ];
      };
    in
    {
      packages.${system} = {
        velocidrone = pkgs.callPackage ./default.nix { };
        default = self.packages.${system}.velocidrone;
      };

      overlays.default = final: prev: {
        velocidrone = final.callPackage ./default.nix { };
      };
    };
}
