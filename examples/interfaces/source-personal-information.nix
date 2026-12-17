{ inputs, ... }:

inputs.sncs.lib.mkInterface {

  name = "personal-information";

  inputs =
    let
      lib = inputs.sncs.lib;
    in
    with lib.types;
    {
      primary-name.type = str;
      belongings.type = attrsOf str;
    };

  outputs =
    let
      lib = inputs.sncs.lib;
    in
    with lib.types;
    {
      primary-name = {
        type = str;
        value = inputs: inputs.primary-name;
      };
      belongings-names = {
        type = attrsOf str;
        value =
          inputs:
          lib.mapAttrs (
            belonging:
            "${inputs.primary-name}'${
              lib.optionalString (!lib.hasSuffix "s" inputs.primary-name) "s"
            } ${belonging}"
          ) inputs.belongings;
      };
    };
}
