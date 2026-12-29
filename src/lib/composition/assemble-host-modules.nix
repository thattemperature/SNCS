# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, lib, ... }:

let

  inherit (config.sncsInternal.helpers)
    homeManagerIntegration
    mkBridgeModule
    resolveHost
    mkTargetFeatureModule
    mkLocalInterfaceModule
    mkForwardedInterfaceModule
    resolveHostDependencies
    validateFeaturePermissions
    ;
  inherit (config.sncsInternal.var) blockedNativeRoots;

  assembleNative = class: record: {
    inherit (record) file;
    module =
      builtins.addErrorContext
        "while selecting ${class} native module ${record.name} from ${record.file}:"
        record.declaration.${class + "Module"};
  };

  assembleInterface = forwarded: record: {
    inherit (record) file;
    module =
      if builtins.elem record.name forwarded then
        mkForwardedInterfaceModule record.declaration
      else
        mkLocalInterfaceModule record.declaration;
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

  assembleBridge =
    catalog: record:
    let
      bridge = record.declaration;
      origin = "bridge ${record.name} (${record.file})";
      child = resolveHost catalog "homeManager" origin bridge.host;
      modules = builtins.addErrorContext "while assembling ${origin} for user ${bridge.user}:" (
        assemble catalog child bridge
      );
    in
    {
      inherit (record) file;
      module = builtins.seq modules (mkBridgeModule bridge modules);
    };

  withLocation = entry: lib.setDefaultModuleLocation entry.file entry.module;

  assemble =
    catalog: host: incomingBridge:
    let
      inherit (resolveHostDependencies catalog host)
        features
        bridges
        nativeModules
        interfaces
        ;

      forwarded = incomingBridge.forward or [ ];
      context = {
        inherit forwarded;
        user = incomingBridge.user or null;
        activeLocalNames = lib.subtractLists forwarded (map (record: record.name) interfaces);
      };
      entries =
        map (assembleNative host.class) nativeModules
        ++ map (assembleInterface forwarded) interfaces
        ++ map (assembleFeature host.class context) features
        ++ map (assembleBridge catalog) bridges;
      integration = lib.optional (bridges != [ ]) (homeManagerIntegration bridges);
      modules = integration ++ map withLocation entries;
    in
    # Force each module (including child assembly) before wrapping its location.
    # Leave callback bodies and option values for the native evaluator.
    lib.foldl' (result: entry: builtins.seq entry.module result) modules entries;

in

{

  sncsInternal.helpers.assembleHostModules = catalog: host: assemble catalog host { };

}
