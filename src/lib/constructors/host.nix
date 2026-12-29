# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, ... }:

let

  inherit (config.sncsInternal.types) host;
  inherit (config.sncsInternal.helpers) validateDeclaration validateHost;

in

{

  flake.lib.mkHost =
    raw:
    let
      declaration = validateDeclaration host validateHost raw;
    in
    builtins.seq declaration {

      sncs.localRegistrations.hosts = [
        {
          inherit (declaration) name;
          inherit declaration;
        }
      ];
    };

}
