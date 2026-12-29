# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, ... }:

let

  inherit (config.sncsInternal.helpers) buildCatalog;

in

{

  flake.flakeModules.default = { config, lib, ... }: {

    options.sncs.catalog = lib.mkOption {
      internal = true;
      readOnly = true;
      # The indexes contain already validated records keyed by arbitrary names.
      type = lib.types.lazyAttrsOf (lib.types.addCheck lib.types.raw builtins.isAttrs);
      description = "Host, feature (including bridge), interface and native module indexes shared by configuration publishers.";
    };

    config.sncs.catalog = buildCatalog config.sncs.registrations;
  };

}
