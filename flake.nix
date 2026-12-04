{
  description = "Patched Linux AirPods daemon for the AirPods Noctalia plugin";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    systems.url = "github:nix-systems/default-linux";
    treefmt-nix.url = "github:numtide/treefmt-nix";
  };

  outputs =
    inputs@{
      flake-parts,
      systems,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import systems;
      imports = [
        inputs.treefmt-nix.flakeModule
      ];

      perSystem =
        { pkgs, ... }:
        let
          librepods = pkgs.callPackage ./default.nix {
            source = inputs.self;
          };
        in
        {
          packages = {
            default = librepods;
            inherit librepods;
          };

          apps = {
            default = {
              type = "app";
              program = "${librepods}/bin/librepods";
            };
            librepods-ctl = {
              type = "app";
              program = "${librepods}/bin/librepods-ctl";
            };
          };

          devShells.default = pkgs.mkShell {
            name = "librepods-dev";

            inputsFrom = [ librepods ];

            packages = [
              pkgs.clang-tools
            ];

            shellHook = ''
              export CMAKE_EXPORT_COMPILE_COMMANDS=1
            '';
          };

          treefmt.programs.nixfmt.enable = true;

          checks.build = librepods;
        };

      flake = {
        nixosModules = {
          default = inputs.self.nixosModules.librepods;
          librepods = import ./module.nix inputs.self;
        };

        overlays.default = final: prev: {
          librepods = inputs.self.packages.${final.system}.librepods;
        };
      };
    };
}
