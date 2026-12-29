# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, lib, ... }:
let
  inherit (inputs) sncs flake-parts;

  # Each consumer has its own self and only the inputs the fixture supplies.
  evalConsumer =
    location: extraInputs: modules:
    let
      evaluation =
        flake-parts.lib.evalFlakeModule
          {
            moduleLocation = location;
            inputs = extraInputs // {
              inherit sncs;
              self = evaluation.config.processedFlake;
            };
          }
          {
            systems = [ ];
            imports = [ sncs.flakeModules.default ] ++ modules;
          };
    in
    evaluation;
in
{
  imports = [
    ./authoring.nix
    ./publication.nix
    ./home-publication.nix
    ./providers.nix
    ./registrations.nix
    ./feature-modules.nix
    ./records.nix
    ./names.nix
    ./native-modules.nix
    ./native-publication.nix
    ./interfaces.nix
    ./interface-modules.nix
    ./bridges.nix
    ./embedded.nix
    ./forwarding.nix
    ./bridge-syncthing.nix
  ];
  options.tests = lib.mkOption {
    # Expected failures must not force the other cases to fail.
    type = lib.types.lazyAttrsOf (lib.types.uniq lib.types.raw);
  };
  config.systems = [ ];
  config._module.args = {
    inherit evalConsumer;
    consumerOutputs =
      location: extraInputs: modules:
      (evalConsumer location extraInputs modules).config.processedFlake;
  };
}
