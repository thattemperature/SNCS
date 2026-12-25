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
          throw "SNCS: duplicate ${category} ${name} in ${entries.${name}.file} and ${file}"
        else
          entries // { ${name} = record; };
    in
    lib.foldl' add { } records;

in

{

  sncsInternal.helpers.buildCatalog =
    registrations:
    let
      host = indexByName "host" registrations.hosts;
      feature = indexByName "feature" registrations.features;
    in
    # Validate both namespaces even when no host is published.
    builtins.seq host (builtins.seq feature { inherit host feature; });

}
