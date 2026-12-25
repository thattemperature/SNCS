{ ... }:

{

  sncsInternal.helpers.mkTargetFeatureModule =
    feature: class:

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
      collisions = lib.intersectLists reads (builtins.attrNames special);
      requires =
        if collisions != [ ] then
          throw "SNCS: conflicting key ${builtins.head collisions} in ${feature.name}"
        else
          special // lib.genAttrs reads (name: config.${name});

      # Only these wrappers distribute over whole configuration fragments.

      check =
        body:
        if !builtins.isAttrs body then
          throw "SNCS: ${feature.name} must return an attribute set"
        else if !(body ? _type) then
          checkRoots body
        else if body._type == "merge" then
          body // { contents = map check body.contents; }
        else if body._type == "if" || body._type == "override" then
          body // { content = check body.content; }
        else
          throw "SNCS: unsupported fragment wrapper in ${feature.name}";

      checkRoots =
        body:
        let
          denied = lib.subtractLists feature.nativeWrites (builtins.attrNames body);
        in
        if denied != [ ] then throw "SNCS: ${feature.name} cannot write ${builtins.head denied}" else body;

    in

    {
      config = builtins.seq requires (
        lib.mkMerge [
          (check ((feature.commonModule or (_: { })) requires))
          (check ((feature.${class + "Module"} or (_: { })) requires))
        ]
      );
    };

}
