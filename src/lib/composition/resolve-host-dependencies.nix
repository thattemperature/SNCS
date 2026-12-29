# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, lib, ... }:

let

  inherit (config.sncsInternal.helpers) resolveHostFeatures;

  # Resolve the first request in host order, before a later request can mask
  # its diagnostic. Compare only names, never module values or callbacks.
  resolveRequests =
    getRequests: lookup: requesters:
    let
      addRequester =
        records: requester:
        let
          add =
            selected: name:
            if builtins.any (record: record.name == name) selected then
              selected
            else
              let
                record = lookup requester name;
              in
              builtins.seq record (selected ++ [ record ]);
        in
        lib.foldl' add records (getRequests requester);
    in
    lib.foldl' addRequester [ ] requesters;

  isBridge = record: record.isBridge or false;

  nativeRequests = feature: feature.declaration.nativeImports;

  interfaceRequests =
    record: if isBridge record then record.declaration.forward else record.declaration.requires;

  resolveNative =
    catalog: host: feature: name:
    let
      record =
        catalog.nativeModule.${name}
          or (throw "SNCS: ${feature.name} requests unknown native module ${name} on ${host.class} host ${host.name}");
    in
    if builtins.hasAttr (host.class + "Module") record.declaration then
      record
    else
      throw "SNCS: ${feature.name} requests native module ${name} on host ${host.name}, but the module does not support ${host.class} (registered in ${record.file})";

  resolveInterface =
    catalog: host: requester: name:
    catalog.interface.${name}
      or (throw "SNCS: ${requester.name} requires unknown interface ${name} on ${host.class} host ${host.name}");

  checkDuplicateBindings =
    host: bridges:
    let
      add =
        seen: bridge:
        let
          inherit (bridge.declaration) user;
          first = seen.${user};
        in
        if builtins.hasAttr user seen then
          throw "SNCS: bridges ${first.name} (${first.file}) and ${bridge.name} (${bridge.file}) bind the same user ${user} on host ${host.name}"
        else
          seen // { ${user} = bridge; };
    in
    lib.foldl' add { } bridges;

in

{

  sncsInternal.helpers.resolveHostDependencies =
    catalog: host:
    let
      selected = resolveHostFeatures catalog host;
      features = builtins.filter (record: !(isBridge record)) selected;
      bridges = builtins.filter isBridge selected;
      nativeModules = resolveRequests nativeRequests (resolveNative catalog host) features;
      # A bridge is a requester on the parent, even if no child reads the output.
      interfaces = resolveRequests interfaceRequests (resolveInterface catalog host) selected;
    in
    builtins.seq (checkDuplicateBindings host bridges) {
      inherit
        features
        bridges
        nativeModules
        interfaces
        ;
    };

}
