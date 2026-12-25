{ lib, ... }:

{

  sncsInternal.helpers = {

    validateDeclaration =
      type: declaration:
      let
        checked =
          (lib.modules.mergeDefinitions [ "declaration" ] type [
            {
              file = "SNCS constructor";
              value = declaration;
            }
          ]).mergedValue;
      in
      builtins.deepSeq checked checked;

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
        checked = builtins.deepSeq record record;
        declaration = builtins.addErrorContext "while validating registration from ${checked.file}:" (
          checkDeclaration checked.declaration
        );
      in
      if checked.name != declaration.name then
        throw "SNCS: registration name ${checked.name} does not match declaration name ${declaration.name} in ${checked.file}"
      else
        checked;
  };

}
