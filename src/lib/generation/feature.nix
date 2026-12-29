# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ ... }:

{

  sncsInternal.helpers.mkTargetFeatureModule =
    feature: class: context:

    {
      lib,
      pkgs,
      options,
      config,
      ...
    }:

    let

      target = { inherit pkgs lib; };
      special = lib.genAttrs feature.specialRequires (name: target.${name});
      # Only the option tree controls which keys exist. Keep config values lazy.
      reads = builtins.filter (name: builtins.hasAttr name options) feature.nativeRequires;
      interfaces = lib.genAttrs feature.requires (name: config.sncs.outputs.${name});
      collisions =
        lib.intersectLists reads feature.specialRequires
        ++ lib.intersectLists feature.requires (reads ++ feature.specialRequires);
      requires =
        if collisions != [ ] then
          throw "SNCS: conflicting key ${builtins.head collisions} in ${feature.name}"
        else
          interfaces // special // lib.genAttrs reads (name: config.${name});

      # Only these wrappers distribute over whole configuration fragments.

      mapFragmentBodies =
        transform: body:
        if !builtins.isAttrs body then
          throw "SNCS: ${feature.name} must return an attribute set"
        else if !(body ? _type) then
          transform body
        else if body._type == "merge" then
          body // { contents = map (mapFragmentBodies transform) body.contents; }
        else if body._type == "if" || body._type == "override" then
          body // { content = mapFragmentBodies transform body.content; }
        else
          throw "SNCS: unsupported fragment wrapper in ${feature.name}";

      checkRoots =
        body:
        let
          denied = lib.subtractLists feature.nativeWrites (builtins.attrNames body);
        in
        if denied != [ ] then throw "SNCS: ${feature.name} cannot write ${builtins.head denied}" else body;

      route =
        body:
        let
          destinations = builtins.attrNames body;
          undeclared = lib.subtractLists feature.extends destinations;
          forwarded = lib.intersectLists context.forwarded destinations;
          # Selection comes from the host. Never evaluate discarded payloads.
          active = builtins.intersectAttrs (lib.genAttrs context.activeLocalNames lib.id) body;
        in
        if undeclared != [ ] then
          throw "SNCS: ${feature.name} cannot extend ${builtins.head undeclared}"
        else if forwarded != [ ] then
          throw "SNCS: ${feature.name} cannot extend forwarded interface ${builtins.head forwarded} for user ${context.user}"
        else if active == { } then
          { }
        else
          { sncs.inputs = active; };

      check = mapFragmentBodies checkRoots;

    in

    {
      config = builtins.seq requires (
        lib.mkMerge [
          (check (feature.commonModule requires))
          (check (feature.${class + "Module"} requires))
          (mapFragmentBodies route (feature.extendModule requires))
        ]
      );
    };

}
