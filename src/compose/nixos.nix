# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, inputs, ... }:

let

  inherit (config.sncsInternal) types;
  inherit (config.sncsInternal.helpers)
    assembleHostModules
    recordType
    resolveHost
    ;
  inherit (inputs.nixpkgs.lib) nixosSystem;

  publish =
    catalog: output: request:
    let
      host = resolveHost catalog "nixos" output request.host;
      modules = assembleHostModules catalog host;
    in
    # Finish selection checks before entering the native evaluator.
    builtins.seq modules (nixosSystem {
      inherit modules;
    });

in

{

  flake.flakeModules.default =
    { config, lib, ... }:
    let
      inherit (config.sncs) catalog;
    in
    {

      options.sncs.nixosConfigurations = lib.mkOption {
        type = lib.types.attrsOf (recordType {
          options.host = lib.mkOption {
            type = types.name;
            description = "Registered NixOS host to publish.";
          };
        });
        default = { };
        description = "NixOS publications keyed by flake output name.";
      };

      # Duplicate registrations are errors even without a publication request.
      config.flake.nixosConfigurations = builtins.seq catalog (
        lib.mapAttrs (publish catalog) config.sncs.nixosConfigurations
      );
    };

}
