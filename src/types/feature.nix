{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;
  callback = lib.mkOption {
    type = types.function;
    default = _: { };
  };

in

{

  sncsInternal.types.feature = config.sncsInternal.helpers.recordType {
    options = {

      name = lib.mkOption { type = lib.types.nonEmptyStr; };

      nativeWrites = lib.mkOption {
        type = lib.types.listOf lib.types.nonEmptyStr;
        default = [ ];
      };
      nativeRequires = lib.mkOption {
        type = lib.types.listOf lib.types.nonEmptyStr;
        default = [ ];
      };
      specialRequires = lib.mkOption {
        type = lib.types.listOf (
          lib.types.enum [
            "pkgs"
            "lib"
          ]
        );
        default = [ ];
      };

      nixosModule = callback;
      homeManagerModule = callback;
      commonModule = callback;
    };
  };

}
