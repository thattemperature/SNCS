# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;
  inherit (config.sncsInternal.helpers) recordType;

  fieldsOf =
    fieldType:
    (lib.types.addCheck (lib.types.attrsOf fieldType) (
      fields: lib.all types.name.check (builtins.attrNames fields)
    ))
    // {
      description = "attribute set of interface fields keyed by ${types.name.description}";
    };

  field = {
    type = lib.mkOption { type = lib.types.optionType; };
  };

  input = recordType { options = field; };

  output = recordType {
    options = field // {
      value = lib.mkOption { type = types.function; };
    };
  };

in

{

  sncsInternal.types.interface = recordType {
    options = {

      name = lib.mkOption { type = types.name; };

      inputs = lib.mkOption {
        type = fieldsOf input;
        default = { };
      };

      outputs = lib.mkOption {
        type = fieldsOf output;
        default = { };
      };
    };
  };

}
