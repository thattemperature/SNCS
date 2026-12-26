{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;

  names = lib.mkOption {
    type = lib.types.listOf lib.types.nonEmptyStr;
    default = [ ];
  };

  callback = lib.mkOption {
    type = types.function;
    default = _: { };
  };

in

{

  sncsInternal.types.feature = config.sncsInternal.helpers.recordType {
    options = {

      name = lib.mkOption { type = lib.types.nonEmptyStr; };

      requires = names;
      extends = names;
      nativeWrites = names;
      nativeRequires = names;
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
      extendModule = callback;
    };
  };

}
