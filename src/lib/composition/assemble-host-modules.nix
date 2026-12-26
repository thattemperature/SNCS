{ config, lib, ... }:

let

  inherit (config.sncsInternal.helpers)
    mkTargetFeatureModule
    mkLocalInterfaceModule
    resolveHostFeatures
    validateFeaturePermissions
    ;
  inherit (config.sncsInternal.var) blockedNativeRoots;

  requiredNames =
    catalog: host: feature:
    let
      check =
        name:
        if builtins.hasAttr name catalog.interface then
          name
        else
          throw "SNCS: ${feature.declaration.name} requires unknown interface ${name} on ${host.class} host ${host.name}";
    in
    map check feature.declaration.requires;

  assembleInterface =
    catalog: name:
    let
      record = catalog.interface.${name};
    in
    {
      inherit (record) file;
      module = mkLocalInterfaceModule record.declaration;
    };

  assembleFeature =
    class: context: feature:
    let
      declaration = validateFeaturePermissions blockedNativeRoots.${class} feature.declaration;
    in
    {
      inherit (feature) file;
      module = builtins.seq declaration (mkTargetFeatureModule declaration class context);
    };

  withLocation = entry: lib.setDefaultModuleLocation entry.file entry.module;

in

{

  sncsInternal.helpers.assembleHostModules =
    catalog: host:
    let
      features = resolveHostFeatures catalog host;
      activeLocalNames = lib.unique (lib.concatMap (requiredNames catalog host) features);
      interfaces = map (assembleInterface catalog) activeLocalNames;
      entries = interfaces ++ map (assembleFeature host.class { inherit activeLocalNames; }) features;
      moduleFunctions = map (entry: entry.module) entries;
    in
    # Force lookup and class-specific checks before the location wrappers
    # hide the functions in lazy imports. Do not invoke their callbacks.
    builtins.deepSeq activeLocalNames (builtins.deepSeq moduleFunctions (map withLocation entries));

}
