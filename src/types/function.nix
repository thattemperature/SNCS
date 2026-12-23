{ lib, ... }:

{

  sncsInternal.types.function = lib.types.mkOptionType {

    name = "sncsFunction";
    description = "function";
    check = builtins.isFunction;
    merge = lib.mergeOneOption;
  };

}
