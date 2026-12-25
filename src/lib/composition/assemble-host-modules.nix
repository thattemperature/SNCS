{ config, lib, ... }:

let

  inherit (config.sncsInternal.helpers)
    mkTargetFeatureModule
    resolveHostFeatures
    validateFeaturePermissions
    ;
  inherit (config.sncsInternal.var) blockedNativeRoots;

  assembleFeature =
    class: feature:
    let
      declaration = validateFeaturePermissions blockedNativeRoots.${class} feature.declaration;
    in
    {
      inherit (feature) file;
      module = builtins.seq declaration (mkTargetFeatureModule declaration class);
    };

  withLocation = entry: lib.setDefaultModuleLocation entry.file entry.module;

in

{

  sncsInternal.helpers.assembleHostModules =
    catalog: host:
    let
      features = resolveHostFeatures catalog host;
      entries = map (assembleFeature host.class) features;
      moduleFunctions = map (entry: entry.module) entries;
    in
    # Force lookup and class-specific checks before the location wrappers
    # hide the functions in lazy imports. Do not invoke their callbacks.
    builtins.deepSeq moduleFunctions (map withLocation entries);

}
