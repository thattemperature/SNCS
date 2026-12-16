# Attributes from source
{
  name, # :str
  requires, # :functionTo (listOf attrs)
  extends, # :functionTo (listOf attrs)
  extendModule, # :functionTo attrs
  commonModule, # :functionTo attrs
  nixosModule, # :functionTo attrs
  homeManagerModule, # :functionTo attrs
  ...
}:

# Output flake-parts file
{ inputs, ... }:

let

  sncsLib = inputs.sncs.lib;
  sncsVar = inputs.sncs.variables;

  metadataModules = sncsVar.featureMetadataModuleName;
  nixosModules = sncsVar.nixosModuleName;
  homeManagerModules = sncsVar.homeManagerModuleName;
  interfaceOptions = sncsVar.interfaceOptionsName;
  interfaceInputs = sncsVar.interfaceInputOptionsName;

  fullName = sncsLib.mkFeatureName name;
  requiresFullNames = sncsLib.getInterfaceNames requires;

in
{

  flake."${metadataModules}".name = {
    name = "${fullName}";
    inherit requires extends;
  };

  flake."${nixosModules}"."${fullName}" =
    { config, lib, ... }:
    let
      realRequires = lib.getAttrs requiresFullNames config."${interfaceOptions}"."${interfaceInputs}";
      commonPart = commonModule realRequires;
      specialPart = nixosModule realRequires;
      commonAssertion = !(commonPart ? "${interfaceOptions}");
      specialAssertion = !(specialPart ? "${interfaceOptions}");
    in
    {
      config = lib.mkMerge [
        commonPart
        specialPart
        {
          assertions = [
            {
              assertion = commonAssertion;
              message = "..."; # TODO
            }
            {
              assertion = specialAssertion;
              message = "..."; # TODO
            }
          ];
        }
      ];
    };

  flake."${homeManagerModules}"."${fullName}" =
    { config, lib, ... }:
    let
      realRequires = lib.getAttrs requiresFullNames config."${interfaceOptions}"."${interfaceInputs}";
      commonPart = commonModule realRequires;
      specialPart = homeManagerModule realRequires;
      commonAssertion = !(commonPart ? "${interfaceOptions}");
      specialAssertion = !(specialPart ? "${interfaceOptions}");
    in
    {
      config = lib.mkMerge [
        commonPart
        specialPart
        {
          assertions = [
            {
              assertion = commonAssertion;
              message = "..."; # TODO
            }
            {
              assertion = specialAssertion;
              message = "..."; # TODO
            }
          ];
        }
      ];
    };

}

# TODO: extend module logic
