# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkBridge {

  name = "thattemperature";

  # Look up a Home Manager host definition, not an evaluated configuration.
  host = "thattemperature";
  user = "thattemperature";

  # The home consumes the explicitly forwarded interface outputs.
  forward = [
    "personal-information"
    "syncthing-private"
    "syncthing-secrets"
  ];

}
