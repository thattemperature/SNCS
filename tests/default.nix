let
  sncs = builtins.getFlake (toString ../.);
  inherit (sncs.inputs) flake-parts nixpkgs;
  suite =
    flake-parts.lib.evalFlakeModule
      {
        inputs = {
          inherit sncs nixpkgs flake-parts;
          self = suite.config.flake;
        };
        moduleLocation = "SNCS tests";
      }
      {
        imports = [ ./suite.nix ];
      };
in
suite.config.tests
