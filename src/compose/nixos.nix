{ config, inputs, ... }:

let

  inherit (config.sncsInternal) types;
  inherit (config.sncsInternal.helpers) assembleHostModules;
  inherit (inputs.nixpkgs.lib) nixosSystem;

  resolveNixosHost =
    catalog: output: name:
    let
      host = catalog.host.${name}.declaration or (throw "SNCS: unknown host ${name} for ${output}");
    in
    if host.class != "nixos" then throw "SNCS: expected nixos host ${name} for ${output}" else host;

  publish =
    catalog: output: request:
    let
      host = resolveNixosHost catalog output request.host;
      modules = assembleHostModules catalog host;
    in
    # Finish selection checks before entering the native evaluator.
    builtins.seq modules (nixosSystem {
      inherit modules;
    });

in

{

  flake.flakeModules.default =
    { config, lib, ... }:
    let
      inherit (config.sncs) catalog;
    in
    {

      options.sncs.nixosConfigurations = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options.host = lib.mkOption {
              type = types.name;
              description = "Registered NixOS host to publish.";
            };
          }
        );
        default = { };
        description = "NixOS publications keyed by flake output name.";
      };

      # Duplicate registrations are errors even without a publication request.
      config.flake.nixosConfigurations = builtins.seq catalog (
        lib.mapAttrs (publish catalog) config.sncs.nixosConfigurations
      );
    };

}
