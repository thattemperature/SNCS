# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

let
  version = "25.11";
in

inputs.sncs.lib.mkFeature {

  name = "basic-settings";

  nativeWrites = [
    "home"
    "system"
  ];

  nixosModule = _: {
    system.stateVersion = version;
  };

  homeManagerModule = _: {
    home.stateVersion = version;
  };

}
