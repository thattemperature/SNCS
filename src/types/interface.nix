{ config, lib, ... }:

let

  inherit (config.sncsInternal.helpers) recordType;

  field = {
    type = lib.mkOption { type = lib.types.optionType; };
  };

  input = recordType { options = field; };

  output = recordType {
    options = field // {
      value = lib.mkOption { type = config.sncsInternal.types.function; };
    };
  };

in

{

  sncsInternal.types.interface = recordType {
    options = {

      name = lib.mkOption { type = lib.types.nonEmptyStr; };

      inputs = lib.mkOption {
        type = lib.types.attrsOf input;
        default = { };
      };

      outputs = lib.mkOption {
        type = lib.types.attrsOf output;
        default = { };
      };
    };
  };

}
