{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;
  inherit (config.sncsInternal.helpers) recordType;

  registrationOf =
    declarationType:
    recordType (
      { options, ... }: {
        options = {

          name = lib.mkOption { type = lib.types.nonEmptyStr; };

          declaration = lib.mkOption { type = declarationType; };
          file = lib.mkOption {
            type = lib.types.str;
            readOnly = true;
          };
        };

        config.file = builtins.head options.name.files;
      }
    );

in

{

  sncsInternal.types = {
    hostRegistration = registrationOf types.host;
    featureRegistration = registrationOf types.feature;
  };

}
