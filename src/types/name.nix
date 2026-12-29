# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ lib, ... }:

let

  # Attribute lookup rejects strings that carry a Nix store dependency.
  lookupKey = (lib.types.addCheck lib.types.nonEmptyStr (key: !(builtins.hasContext key))) // {
    description = "non-empty, context-free lookup key";
  };

  # Reserve leading underscores only for SNCS identifiers.
  name = (lib.types.addCheck lookupKey (name: !(lib.hasPrefix "_" name))) // {
    description = "non-empty, context-free SNCS name not starting with an underscore";
  };

in

{

  sncsInternal.types = { inherit lookupKey name; };

}
