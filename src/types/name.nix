{ lib, ... }:

{

  # Reserve module syntax such as _type and future internal names.
  sncsInternal.types.name =
    (lib.types.addCheck lib.types.nonEmptyStr (name: !(lib.hasPrefix "_" name)))
    // {
      description = "non-empty SNCS name not starting with an underscore";
    };

}
