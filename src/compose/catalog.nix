{ config, ... }:

let

  inherit (config.sncsInternal.helpers) buildCatalog;

in

{

  flake.flakeModules.default = { config, lib, ... }: {

    options.sncs.catalog = lib.mkOption {
      internal = true;
      readOnly = true;
      # The indexes contain already validated records keyed by arbitrary names.
      type = lib.types.lazyAttrsOf (lib.types.addCheck lib.types.raw builtins.isAttrs);
      description = "Host, feature and interface indexes shared by configuration publishers.";
    };

    config.sncs.catalog = buildCatalog config.sncs.registrations;
  };

}
