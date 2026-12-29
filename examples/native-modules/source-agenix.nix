# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkNativeModule {

  name = "agenix";

  nixosModule = inputs.agenix.nixosModules.default;
  homeManagerModule = inputs.agenix.homeManagerModules.default;

}
