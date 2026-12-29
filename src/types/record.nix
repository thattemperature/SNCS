# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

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

      # The submodule merge below must not unwrap another definition property.
      check = value: builtins.isAttrs value && !(value ? _module) && !(value ? _type);

      merge =
        location: definitions: (lib.modules.mergeDefinitions location fields definitions).mergedValue;
      getSubOptions = fields.getSubOptions;
    };

}
