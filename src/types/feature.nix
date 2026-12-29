# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ config, lib, ... }:

let

  inherit (config.sncsInternal) types;

  names = lib.mkOption {
    type = lib.types.listOf types.name;
    default = [ ];
  };

  # These keys belong to the native evaluator, not the SNCS catalog.
  nativeRoots = lib.mkOption {
    type = lib.types.listOf types.lookupKey;
    default = [ ];
  };

  specialKey =
    (lib.types.addCheck (lib.types.enum [
      "pkgs"
      "lib"
    ]) types.lookupKey.check)
    // {
      description = "context-free special argument name (pkgs or lib)";
    };

  callback = lib.mkOption {
    type = types.function;
    default = _: { };
  };

in

{

  sncsInternal.types.feature = config.sncsInternal.helpers.recordType {
    options = {

      name = lib.mkOption { type = types.name; };

      requires = names;
      extends = names;
      nativeImports = names;
      nativeWrites = nativeRoots;
      nativeRequires = nativeRoots;
      specialRequires = lib.mkOption {
        type = lib.types.listOf specialKey;
        default = [ ];
      };

      nixosModule = callback;
      homeManagerModule = callback;
      commonModule = callback;
      extendModule = callback;
    };
  };

}
