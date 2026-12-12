{
  description = "Nix/OS\Darwin config flake";

  outputs =
    { self, ... }:
    let
      # Inputs are tack pins (.tack/pins.toml), not flake inputs.
      pins = import ./.tack;
      # flake-parts derives inputs' from self.inputs, which is empty without flake inputs.
      inputs = pins // {
        self = self // {
          inputs = pins;
        };
      };
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } ({
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      imports = [
        (inputs.import-tree ./modules)
        inputs.home-manager.flakeModules.home-manager
        inputs.nix-darwin.flakeModules.default
      ];

      flake = {
        # Host configurations are defined in modules/hosts/*/configuration.nix
      };

      perSystem =
        {
          pkgs,
          inputs',
          ...
        }:
        let
          pythonEnv = import ./modules/_files/pythonEnv.nix { inherit pkgs; };
        in
        {
          # Formatters per system
          formatter = pkgs.nixfmt-tree;
          packages = {
            inherit pythonEnv;
          }
          // pkgs.lib.optionalAttrs pkgs.stdenv.isLinux {
            hyprland-test = import ./modules/_files/hypr/test-runner.nix {
              inherit pkgs;
              shan-shui-saver = inputs'.shan-shui-saver.packages.default;
            };
          };
          devShells.python = pkgs.mkShell {
            packages = [ pythonEnv ];
          };
        };
    });
}
