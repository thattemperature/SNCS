{ config, lib, ... }:

{

  sncsInternal.types.host = config.sncsInternal.helpers.recordType {
    options = {

      name = lib.mkOption { type = lib.types.nonEmptyStr; };

      class = lib.mkOption {
        type = lib.types.enum [
          "nixos"
          "homeManager"
        ];
      };

      features = lib.mkOption {
        type = lib.types.listOf lib.types.nonEmptyStr;
        default = [ ];
      };
    };
  };

}
