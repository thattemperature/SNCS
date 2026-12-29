# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, ... }:

let

  inherit (config.sncsInternal) types;

in

{

  flake.flakeModules.default =
    { config, lib, ... }:
    let
      inherit (config.sncs) localRegistrations providers;
    in
    {

      options.sncs.localRegistrations = lib.mkOption {
        internal = true;
        type = types.localRegistrations;
        default = { };
        description = "Local declarations exported by this flake.";
      };

      options.sncs.providers = lib.mkOption {
        type = lib.types.listOf types.provider;
        default = [ ];
        description = "Explicit SNCS provider outputs, e.g. [ inputs.shared.sncs ].";
      };

      options.sncs.registrations = lib.mkOption {
        internal = true;
        readOnly = true;
        # Both inputs are already typed. Keep the records and their source labels intact.
        type = lib.types.attrsOf (lib.types.listOf (lib.types.addCheck lib.types.raw builtins.isAttrs));
        description = "Local and explicitly provided registrations, grouped by category.";
      };

      config = {

        flake.sncs = localRegistrations;

        sncs.registrations = {
          hosts = localRegistrations.hosts ++ lib.concatMap (provider: provider.hosts) providers;
          features = localRegistrations.features ++ lib.concatMap (provider: provider.features) providers;
          bridges = localRegistrations.bridges ++ lib.concatMap (provider: provider.bridges) providers;
          interfaces =
            localRegistrations.interfaces ++ lib.concatMap (provider: provider.interfaces) providers;
          nativeModules =
            localRegistrations.nativeModules ++ lib.concatMap (provider: provider.nativeModules) providers;
        };
      };
    };

}
