# Attributes from source
{
  name, # :str
  inputs-src, # attrsOf optionType
  outputs, # attrsOf (submodule {...})
}:

# Output flake-parts file
{ inputs, ... }:

let

  sncsLib = inputs.sncs.lib;
  sncsVar = inputs.sncs.variables;

  metadataModules = sncsVar.InterfaceMetadataModuleName;
  nixosModules = sncsVar.nixosModuleName;
  homeManagerModules = sncsVar.homeManagerModuleName;
  interfaceOptions = sncsVar.interfaceOptionsName;
  interfaceInputs = sncsVar.interfaceInputOptionsName;
  interfaceOutputs = sncsVar.interfaceOutputOptionsName;

  fullName = sncsLib.mkInterfaceName name;
  outputsTypes = sncsLib.getInterfaceOutputsTypes outputs;

in

{

  flake."${metadataModules}".name = {
    name = fullName;
    inputs = inputs-src;
    outputs = outputsTypes;
  };

  flake."${nixosModules}"."${fullName}" =
    { config, ... }:
    let
      realInputs = config."${interfaceOptions}"."${interfaceInputs}"."${fullName}";
    in
    {
      options."${interfaceOptions}" = {
        "${interfaceInputs}"."${fullName}" = sncsLib.mkInputsOptions inputs-src;
        "${interfaceOutputs}"."${fullName}" = sncsLib.mkOutputsOptions outputs realInputs;
      };
      config.assertions = [
        # The output should not be modified elsewhere
        # Could check by the priority
      ];
    };
}
