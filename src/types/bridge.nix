# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;

in

{

  sncsInternal.types.bridge = config.sncsInternal.helpers.recordType {
    options = {

      name = lib.mkOption { type = types.name; };

      host = lib.mkOption { type = types.name; };

      # A NixOS account key can start with an underscore.
      user = lib.mkOption { type = types.lookupKey; };

      forward = lib.mkOption {
        type = lib.types.listOf types.name;
        default = [ ];
      };
    };
  };

}
