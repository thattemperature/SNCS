{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;
  inherit (config.sncsInternal.helpers)
    recordType
    validateRegistration
    validateFeaturePermissions
    ;
  inherit (config.sncsInternal.var) blockedNativeRoots;

  registrationFields = declarationType: {
    name = lib.mkOption { type = lib.types.nonEmptyStr; };
    declaration = lib.mkOption { type = declarationType; };
    file = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
    };
  };

  localRegistration =
    declarationType:
    recordType (
      { options, ... }: {
        options = registrationFields declarationType;
        config.file = builtins.head options.name.files;
      }
    );

  # The provider has already assigned the source label. Preserve it for
  # diagnostics without defining the read-only field a second time.
  providedRegistration =
    declarationType:
    recordType {
      options = registrationFields declarationType;
    };

  registrationOptions = registrationType: {
    hosts = lib.mkOption {
      type = lib.types.listOf (registrationType types.host);
      default = [ ];
      apply = map (validateRegistration lib.id);
      description = "Host definitions before duplicate detection.";
    };

    features = lib.mkOption {
      type = lib.types.listOf (registrationType types.feature);
      default = [ ];
      apply = map (validateRegistration (validateFeaturePermissions blockedNativeRoots.common));
      description = "Feature declarations before duplicate detection.";
    };
  };

in

{

  sncsInternal.types = {

    localRegistrations = recordType {
      options = registrationOptions localRegistration;
    };

    provider = recordType {
      options = registrationOptions providedRegistration;
    };
  };

}
