{ config, ... }:

let

  inherit (config.sncsInternal.types) interface;
  inherit (config.sncsInternal.helpers) validateDeclaration validateInterface;

in

{

  flake.lib.mkInterface =
    raw:
    let
      declaration = validateDeclaration interface validateInterface raw;
    in
    builtins.seq declaration {

      sncs.localRegistrations.interfaces = [
        {
          inherit (declaration) name;
          inherit declaration;
        }
      ];
    };

}
