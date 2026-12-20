# Design sketch of mkNativeModule's result, not a public source module.
{ var, helpers }:
declaration@{
  name,
  nixosModule ? null,
  homeManagerModule ? null,
}:
let
  # The class field names match the target callback names in var.
  providedClasses = builtins.filter (
    class: (declaration.${var.targetCallbackNames.${class}} or null) != null
  ) var.classes;

  moduleExports = map (class: {
    inherit class name;
    kind = "native";
    module = declaration.${var.targetCallbackNames.${class}};
  }) providedClasses;
in
assert
  providedClasses != [ ] || throw "Native module '${name}' must provide at least one target module.";
# Registration makes these candidates available; only a selected
# feature's nativeImports request puts one into a host's imports.
helpers.emitRegistration {
  kind = "native";
  inherit name declaration;
} moduleExports
