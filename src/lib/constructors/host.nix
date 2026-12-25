{ config, ... }:

let

  inherit (config.sncsInternal.types) host;
  inherit (config.sncsInternal.helpers) validateDeclaration;

in

{

  flake.lib.mkHost =
    raw:
    let
      declaration = validateDeclaration host raw;
    in
    builtins.seq declaration {

      sncs.localRegistrations.hosts = [
        {
          inherit (declaration) name;
          inherit declaration;
        }
      ];
    };

}
