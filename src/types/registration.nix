{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;
  inherit (config.sncsInternal.helpers)
    recordType
    validateRegistration
    validateHost
    validateInterface
    validateFeature
    ;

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
      apply = map (validateRegistration validateHost);
      description = "Host definitions before duplicate detection.";
    };

    interfaces = lib.mkOption {
      type = lib.types.listOf (registrationType types.interface);
      default = [ ];
      apply = map (validateRegistration validateInterface);
      description = "Interface declarations before duplicate detection.";
    };

    features = lib.mkOption {
      type = lib.types.listOf (registrationType types.feature);
      default = [ ];
      apply = map (validateRegistration validateFeature);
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
