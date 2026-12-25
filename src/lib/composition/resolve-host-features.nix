{ lib, ... }:

{

  sncsInternal.helpers.resolveHostFeatures =
    catalog: host:
    let
      lookupFeature =
        name: catalog.feature.${name} or (throw "SNCS: unknown feature ${name} for host ${host.name}");
    in
    map lookupFeature (lib.unique host.features);

}
