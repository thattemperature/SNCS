{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;

  interfaces = lib.mkOption {
    type = lib.types.listOf types.name;
    default = [ ];
  };

  # These keys belong to the native evaluator, not the SNCS catalog.
  nativeRoots = lib.mkOption {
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

      name = lib.mkOption { type = types.name; };

      requires = interfaces;
      extends = interfaces;
      nativeWrites = nativeRoots;
      nativeRequires = nativeRoots;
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
