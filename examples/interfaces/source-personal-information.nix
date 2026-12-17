{ inputs, ... }:

inputs.sncs.lib.mkInterface {

  name = "personal-information";

  inputs =
    lib: with lib.types; {
      primary-name.type = str;
      belongings.type = attrsOf str;
    };

  outputs =
    lib: inputs: with lib.types; {
      primary-name = {
        type = str;
        value = inputs.primary-name;
      };
      belongings-names = {
        type = attrsOf str;
        value = lib.mapAttrs (
          belonging:
          "${inputs.primary-name}'${
            lib.optionalString (!lib.hasSuffix "s" inputs.primary-name) "s"
          } ${belonging}"
        ) inputs.belongings;
      };
    };
}
