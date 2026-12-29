# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;
  inherit (config.sncsInternal.helpers) recordType;

  # Use the module shape check without wrapping the original value in imports.
  variant = lib.mkOption {
    type = (lib.types.addCheck lib.types.raw lib.types.deferredModule.check) // {
      description = "native module";
    };
  };

  declaration = recordType {
    options = {
      name = lib.mkOption { type = types.name; };
      nixosModule = variant;
      homeManagerModule = variant;
    };
  };

in

{

  sncsInternal.types.nativeModule = declaration // {
    # A submodule exposes even its undefined options. Keep only supplied keys
    # without reading isDefined, which can force an unused target's value.
    merge =
      loc: defs:
      let
        supplied = lib.mergeOneOption loc defs;
        checked = declaration.merge loc defs;
      in
      builtins.intersectAttrs supplied checked // { inherit (checked) name; };
  };

}
