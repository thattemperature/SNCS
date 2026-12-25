{ config, ... }:

let

  inherit (config.sncsInternal.types) localRegistrations;

in

{

  flake.flakeModules.default = { lib, ... }: {

    options.sncs.localRegistrations = lib.mkOption {
      internal = true;
      type = localRegistrations;
      default = { };
      description = "Local declarations exported by this flake.";
    };
  };

}
