# Design sketch of mkInterface's result, not a public source module.
# Both module variants use the same output declaration and option helper.

{
  lib,
  var,
  helpers,
}:

interface:

let

  inputPath = var.interfaceInputsPath ++ [ interface.name ];
  outputPath = var.interfaceOutputsPath ++ [ interface.name ];

  mkLocalInterfaceModule =
    { config, ... }:
    let
      inputs = lib.attrByPath inputPath { } config;
      valueFor = name: interface.outputs.${name}.value inputs;
    in
    {
      options = lib.recursiveUpdate (lib.setAttrByPath inputPath (helpers.mkInterfaceInputOptions interface.inputs)) (
        lib.setAttrByPath outputPath (helpers.mkInterfaceOutputOptions interface.outputs valueFor)
      );
    };

  mkForwardingInterfaceModule =
    { osConfig, ... }:
    let
      valueFor = name: lib.getAttrFromPath (outputPath ++ [ name ]) osConfig;
    in
    {
      options = lib.setAttrByPath outputPath (
        helpers.mkInterfaceOutputOptions interface.outputs valueFor
      );
    };

  localExports = map (class: {
    inherit class;
    kind = "interface";
    inherit (interface) name;
    module = mkLocalInterfaceModule;
  }) var.classes;

  forwardingExport = {
    class = "homeManager";
    kind = "forwarding";
    inherit (interface) name;
    module = mkForwardingInterfaceModule;
  };
in
helpers.emitRegistration {
  kind = "interface";
  inherit (interface) name;
  declaration = interface;
} (localExports ++ [ forwardingExport ])
