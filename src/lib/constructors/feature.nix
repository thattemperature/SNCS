# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, ... }:

let

  inherit (config.sncsInternal.types) feature;
  inherit (config.sncsInternal.helpers) validateDeclaration validateFeature;

in

{

  flake.lib.mkFeature =
    raw:
    let
      declaration = validateDeclaration feature validateFeature raw;
    in
    builtins.seq declaration {

      sncs.localRegistrations.features = [
        {
          inherit (declaration) name;
          inherit declaration;
        }
      ];
    };

}
