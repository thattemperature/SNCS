{ lib, ... }:

{

  sncsInternal.helpers.recordType =
    schema:
    let
      fields = lib.types.submodule schema;
    in
    lib.types.mkOptionType {

      name = "sncsRecord";
      description = "SNCS attribute record";

      check = value: builtins.isAttrs value && !(value ? _module);

      merge =
        location: definitions: (lib.modules.mergeDefinitions location fields definitions).mergedValue;
      getSubOptions = fields.getSubOptions;
    };

}
