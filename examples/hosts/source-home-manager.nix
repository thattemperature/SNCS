# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkHost {

  name = "thattemperature";
  class = "homeManager";

  features = [
    "home-thattemperature"
    "basic-settings"

    "syncthing"
    "cli-tools"

    # If work standalone, add these features
    # "thattemperature-personal"
    # "syncthing-peers"
    # "agenix-syncthing"
  ];

}
