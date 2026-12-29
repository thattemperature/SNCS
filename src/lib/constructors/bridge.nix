# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, ... }:

let

  inherit (config.sncsInternal.types) bridge;
  inherit (config.sncsInternal.helpers) validateDeclaration validateBridge;

in

{

  flake.lib.mkBridge =
    raw:
    let
      declaration = validateDeclaration bridge validateBridge raw;
    in
    builtins.seq declaration {

      sncs.localRegistrations.bridges = [
        {
          inherit (declaration) name;
          inherit declaration;
        }
      ];
    };

}
