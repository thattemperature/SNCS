# Design sketch of mkNativeModule's result, not a public source module.

{ var, helpers }:

declaration:

let

  # The class field names match the target callback names in var.
  providedClasses = builtins.filter (
    class: (declaration.${var.targetCallbackNames.${class}} or null) != null
  ) var.supportedTargetClasses;

  moduleExports = map (class: {
    inherit (declaration) name;
    inherit class;
    kind = "native";
    module = declaration.${var.targetCallbackNames.${class}};
  }) providedClasses;

in

assert
  providedClasses != [ ]
  || throw "Native module '${declaration.name}' must provide at least one target module.";
# Registration makes these candidates available; only a selected
# feature's nativeImports request puts one into a host's imports.
helpers.emitRegistration "nativeModules" {
  inherit (declaration) name;
  inherit declaration;
} moduleExports
