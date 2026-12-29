# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "home-thattemperature";

  nativeWrites = [ "home" ];

  homeManagerModule = _: {
    home = {
      username = "thattemperature";
      homeDirectory = "/home/thattemperature";
    };
  };

}
