{ lib, ... }:

{

  options.sncsInternal = {

    types = lib.mkOption {
      internal = true;
      type = lib.types.lazyAttrsOf lib.types.optionType;
      description = "Private types for SNCS declarations and registrations.";
    };

    var = lib.mkOption {
      internal = true;
      type = lib.types.lazyAttrsOf lib.types.raw;
      description = "Shared constants for the SNCS implementation.";
    };

    helpers = lib.mkOption {
      internal = true;
      type = lib.types.lazyAttrsOf lib.types.raw;
      description = "Private helpers shared between SNCS modules.";
    };
  };

}
