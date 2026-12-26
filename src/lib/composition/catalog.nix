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
      interface = indexByName "interface" registrations.interfaces;
    in
    # Check every index even when no host is published. Leave record values lazy.
    builtins.seq host (
      builtins.seq feature (builtins.seq interface { inherit host feature interface; })
    );

}
