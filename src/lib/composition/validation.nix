# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, lib, ... }:

{

  sncsInternal.helpers = {

    validateDeclaration =
      type: check: declaration:
      # Check the original constructor argument before Nix removes wrappers.
      if !(type.check declaration) then
        throw "SNCS constructor: declaration is not of type ${type.description}; use a plain attribute set without _module or _type"
      else
        check (
          (lib.modules.mergeDefinitions [ "declaration" ] type [
            {
              file = "SNCS constructor";
              value = declaration;
            }
          ]).mergedValue
        );

    validateHost = host: builtins.deepSeq host host;

    validateBridge = bridge: builtins.deepSeq bridge bridge;

    validateNativeModule =
      declaration:
      if declaration ? nixosModule || declaration ? homeManagerModule then
        builtins.seq declaration.name declaration
      else
        throw "SNCS: native module ${declaration.name} needs at least one target";

    validateInterface =
      interface:
      let
        # Force the schema checks, not the internals of an option type: a
        # submodule type can contain an evaluator with missing required values.
        input = field: builtins.seq field.type true;
        output = field: builtins.seq field.type (builtins.seq field.value true);
      in
      builtins.deepSeq [
        interface.name
        (map input (builtins.attrValues interface.inputs))
        (map output (builtins.attrValues interface.outputs))
      ] interface;

    validateFeature =
      feature:
      let
        inherit (config.sncsInternal) helpers var;
        overlap = lib.intersectLists feature.requires feature.extends;
      in
      if overlap != [ ] then
        throw "SNCS: ${feature.name} cannot require and extend ${builtins.head overlap}"
      else
        builtins.deepSeq feature (helpers.validateFeaturePermissions var.blockedNativeRoots.common feature);

    validateFeaturePermissions =
      blockedRoots: feature:
      let
        readsWithoutWritePermission = lib.subtractLists feature.nativeWrites feature.nativeRequires;
        forbidden = lib.intersectLists blockedRoots feature.nativeWrites;
      in
      if readsWithoutWritePermission != [ ] then
        throw "SNCS: ${feature.name} cannot read ${builtins.head readsWithoutWritePermission} without nativeWrites"
      else if forbidden != [ ] then
        throw "SNCS: ${feature.name} cannot request ${builtins.head forbidden}"
      else
        feature;

    validateRegistration =
      checkDeclaration: record:
      let
        declaration = builtins.addErrorContext "while validating registration from ${record.file}:" (
          checkDeclaration record.declaration
        );
      in
      # A local file label is derived from the name definition. Demand the
      # name first so an absent name reports the missing option, not head [].
      if record.name != declaration.name then
        throw "SNCS: registration name ${record.name} does not match declaration name ${declaration.name} in ${record.file}"
      else
        builtins.seq record.file record;
  };

}
