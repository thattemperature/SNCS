{ config, ... }:

let

  inherit (config.sncsInternal.types) hostRegistration featureRegistration;
  inherit (config.sncsInternal.helpers) validateRegistration validateFeaturePermissions;
  inherit (config.sncsInternal.var) blockedNativeRoots;

  checkFeature = validateFeaturePermissions blockedNativeRoots.common;

in

{

  flake.flakeModules.default = { lib, ... }: {
    options.sncs.registrations = {

      hosts = lib.mkOption {
        internal = true;
        type = lib.types.listOf hostRegistration;
        apply = map (validateRegistration lib.id);
        default = [ ];
        description = "Host definitions before duplicate detection.";
      };

      features = lib.mkOption {
        internal = true;
        type = lib.types.listOf featureRegistration;
        apply = map (validateRegistration checkFeature);
        default = [ ];
        description = "Feature declarations before duplicate detection.";
      };
    };
  };

}
