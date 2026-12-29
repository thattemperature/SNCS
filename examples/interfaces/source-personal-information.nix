# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkInterface {

  name = "personal-information";

  inputs =
    let
      inherit (inputs.sncs) lib;
    in
    {
      primary-name.type = lib.types.str;
      belongings.type = lib.types.attrsOf lib.types.str;
    };

  outputs =
    let
      inherit (inputs.sncs) lib;
    in
    {
      primary-name = {
        type = lib.types.str;
        value = data: data.primary-name;
      };

      # Keep stable keys: work = "laptop" becomes work = "Alice's laptop".
      belongings-names = {
        type = lib.types.attrsOf lib.types.str;
        value =
          data:
          let
            name = data.primary-name;
            suffix = if lib.hasSuffix "s" name then "'" else "'s";
          in
          lib.mapAttrs (_: label: "${name}${suffix} ${label}") data.belongings;
      };
    };
}
