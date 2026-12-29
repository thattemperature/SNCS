# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ lib, ... }:

let

  indexByName =
    category: records:
    let
      add =
        entries: record:
        let
          inherit (record) name file;
        in
        if builtins.hasAttr name entries then
          let
            first = entries.${name};
            kind = if first.isBridge or false then "bridge" else category;
          in
          throw "SNCS: duplicate ${kind} ${name} in ${first.file} and ${file}"
        else
          entries // { ${name} = record; };
    in
    lib.foldl' add { } records;

in

{

  sncsInternal.helpers.buildCatalog =
    registrations:
    let
      catalog = {
        host = indexByName "host" registrations.hosts;
        # Hosts select bridges by feature name. Tag only the internal records,
        # leaving the provider schema and ordinary feature records unchanged.
        feature = indexByName "feature" (
          registrations.features ++ map (record: record // { isBridge = true; }) registrations.bridges
        );
        interface = indexByName "interface" registrations.interfaces;
        nativeModule = indexByName "native module" registrations.nativeModules;
      };
    in
    # Check every index even without publications. Leave record values lazy.
    lib.foldl' (result: index: builtins.seq index result) catalog (builtins.attrValues catalog);

}
