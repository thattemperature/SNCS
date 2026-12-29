# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ lib, ... }:

{

  sncsInternal.types.function = lib.types.mkOptionType {

    name = "sncsFunction";
    description = "function";
    check = builtins.isFunction;
    merge = lib.mergeOneOption;
  };

}
