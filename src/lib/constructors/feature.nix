{ config, ... }:

let

  inherit (config.sncsInternal.types) feature;
  inherit (config.sncsInternal.var) blockedNativeRoots;
  inherit (config.sncsInternal.helpers) validateDeclaration validateFeaturePermissions;

in

{

  flake.lib.mkFeature =
    raw:
    let
      declaration = validateFeaturePermissions blockedNativeRoots.common (
        validateDeclaration feature raw
      );
    in
    builtins.seq declaration {

      sncs.localRegistrations.features = [
        {
          inherit (declaration) name;
          inherit declaration;
        }
      ];
    };

}
