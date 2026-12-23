# Design sketch of mkFeature's result, not a public source module.
# The private dependencies are explicit here to show the helper calls.

{ var, helpers }:

rawFeature:

let

  feature = helpers.normalizeFeatureDeclaration rawFeature;

  # Assembly supplies the class and routing data before the evaluator
  # asks which configuration keys this module defines.
  mkTargetFeatureModule =
    class: context:
    {
      config,
      options,
      pkgs,
      lib,
      ...
    }:
    let
      interfaceOutputs = lib.attrByPath var.interfaceOutputsPath { } config;
      requires = helpers.buildRequires feature {
        inherit config options interfaceOutputs;
        # Validate specialRequires names in metadata. A missing evaluator
        # argument fails only when its value is demanded.
        targetArguments = { inherit pkgs lib; };
      };

      # Both guards traverse only mkMerge, mkIf and mkOverride at the
      # fragment boundary. Option-level wrappers stay with the evaluator.
      check = helpers.checkNativeFragment feature var.blockedNativeRoots.${class};
      targetCallback = feature.${var.targetCallbackNames.${class}} or (_: { });
      common = (feature.commonModule or (_: { })) requires;
      target = targetCallback requires;
      contributions = (feature.extendModule or (_: { })) requires;
    in
    {
      # Check the supplied keys even if every callback ignores requires.
      # buildRequires leaves the values lazy.
      config = builtins.seq requires (
        lib.mkMerge [
          (check common)
          (check target)
          (helpers.routeInterfaceContributions feature context contributions)
        ]
      );
    };

in

helpers.emitRegistration {
  kind = "feature";
  inherit (feature) name;
  declaration = feature;
  # Store a factory on the private record, not in flake.modules.
  mkModule = mkTargetFeatureModule;
} [ ]
