# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkHost {

  name = "laptop";
  class = "nixos";

  features = [
    "host-laptop"
    "basic-settings"

    "thattemperature-personal"
    "syncthing-peers"
    "agenix-syncthing"

    "thattemperature"
  ];

}
