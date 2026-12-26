{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;

in

{

  sncsInternal.types.host = config.sncsInternal.helpers.recordType {
    options = {

      name = lib.mkOption { type = types.name; };

      class = lib.mkOption {
        type = lib.types.enum config.sncsInternal.var.supportedTargetClasses;
      };

      features = lib.mkOption {
        type = lib.types.listOf types.name;
        default = [ ];
      };
    };
  };

}
