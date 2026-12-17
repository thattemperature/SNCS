# Attributes from source
{
  name, # :str
  requires, # :functionTo (listOf interfaceType)
  extends, # :functionTo (listOf interfaceType)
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
  interfaceOutputs = sncsVar.interfaceOutputOptionsName;

  fullName = sncsLib.mkFeatureName name;
  requiresFullNames = sncsLib.getInterfaceNames requires;

in
{

  # Save the metadata in a special module
  flake."${metadataModules}".name = {
    name = fullName;
    inherit requires extends;
  };

  flake."${nixosModules}"."${fullName}" =
    { config, ... }:
    let
      # Filter out other config to control the data flow
      realRequires =
        sncsLib.getAttrs requiresFullNames
          config."${interfaceOptions}"."${interfaceOutputs}";
      commonPart = commonModule realRequires;
      specialPart = nixosModule realRequires;
      # Should not touch the interfaces here
      commonAssertion = !(commonPart ? "${interfaceOptions}");
      specialAssertion = !(specialPart ? "${interfaceOptions}");
      # Push data to extends
      extendPart = extendModule realRequires;
    in
    {
      config = sncsLib.mkMerge [
        commonPart
        specialPart
        {
          "${interfaceOptions}"."${interfaceInputs}" = extendPart;
        }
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

  # Just like nixosModules
  flake."${homeManagerModules}"."${fullName}" =
    { config, ... }:
    let
      realRequires =
        sncsLib.getAttrs requiresFullNames
          config."${interfaceOptions}"."${interfaceOutputs}";
      commonPart = commonModule realRequires;
      specialPart = homeManagerModule realRequires;
      commonAssertion = !(commonPart ? "${interfaceOptions}");
      specialAssertion = !(specialPart ? "${interfaceOptions}");
      extendPart = extendModule realRequires;
    in
    {
      config = sncsLib.mkMerge [
        commonPart
        specialPart
        {
          "${interfaceOptions}"."${interfaceInputs}" = extendPart;
        }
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
