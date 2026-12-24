# Design sketch of mkInterface's result, not a public source module.
# The local module evaluates each output. The forwarding module only reads it.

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
      # Pass the parent value through unchanged. Boxing keeps even an
      # attribute set with a _type field out of Nix's definition syntax.
      forward =
        name: _:
        lib.mkOption {
          type = lib.types.raw;
          readOnly = true;
          default.value = lib.getAttrFromPath (outputPath ++ [ name ]) osConfig;
          apply = box: box.value;
        };
    in
    {
      options = lib.setAttrByPath outputPath (lib.mapAttrs forward interface.outputs);
    };

  localExports = map (class: {
    inherit class;
    kind = "interface";
    inherit (interface) name;
    module = mkLocalInterfaceModule;
  }) var.supportedTargetClasses;

  forwardingExport = {
    class = "homeManager";
    kind = "forwarding";
    inherit (interface) name;
    module = mkForwardingInterfaceModule;
  };

in

helpers.emitRegistration "interfaces" {
  inherit (interface) name;
  declaration = interface;
} (localExports ++ [ forwardingExport ])
