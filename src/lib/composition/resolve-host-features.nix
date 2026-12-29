# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ lib, ... }:

{

  sncsInternal.helpers.resolveHostFeatures =
    catalog: host:
    let
      lookupFeature =
        name:
        let
          record = catalog.feature.${name} or (throw "SNCS: unknown feature ${name} for host ${host.name}");
        in
        if (record.isBridge or false) && host.class != "nixos" then
          throw "SNCS: ${host.class} host ${host.name} cannot select bridge ${name} (${record.file})"
        else
          record;
    in
    map lookupFeature (lib.unique host.features);

}
