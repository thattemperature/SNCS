# Design sketch of mkFeature's result, not a public source module.
# The private dependencies are explicit here to show the helper calls.
{ var, helpers }:
rawFeature:
let
  feature = helpers.normalizeFeatureDeclaration rawFeature;

  mkTargetFeatureModule =
    class:
    # assembleHostModules installs this private argument per evaluation.
    {
      config,
      options,
      pkgs,
      lib,
      sncsTargetContext,
      ...
    }:
    let
      interfaceOutputs = lib.attrByPath var.interfaceOutputsPath { } config;
      requires = helpers.buildRequires feature {
        inherit config options interfaceOutputs;
        targetArguments = { inherit pkgs lib; };
      };

      check = helpers.checkNativeFragment feature var.blockedNativeRoots.${class};
      targetCallback = feature.${var.targetCallbackNames.${class}} or (_: { });
      common = (feature.commonModule or (_: { })) requires;
      target = targetCallback requires;
      contributions = (feature.extendModule or (_: { })) requires;
    in
    {
      config = lib.mkMerge [
        (check common)
        (check target)
        (helpers.routeInterfaceContributions feature sncsTargetContext contributions)
      ];
    };

  moduleExports = map (class: {
    inherit class;
    kind = "feature";
    inherit (feature) name;
    module = mkTargetFeatureModule class;
  }) var.classes;
in
helpers.emitRegistration {
  kind = "feature";
  inherit (feature) name;
  declaration = feature;
} moduleExports
