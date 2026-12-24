{ ... }:

{

  flake.flakeModules.default = { lib, ... }: {

    options.sncs.nixosConfigurations = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options.host = lib.mkOption {
            type = lib.types.nonEmptyStr;
            description = "Registered NixOS host to publish.";
          };
        }
      );
      default = { };
      description = "NixOS publications keyed by flake output name.";
    };
  };

}
