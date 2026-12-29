# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

# Provide laptopId and phoneId alongside this module; they are not included.
# Each file is a Nix expression containing a quoted Syncthing device ID.

{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "syncthing-peers";

  extends = [ "syncthing-private" ];

  extendModule = _: {
    syncthing-private.peers = {
      laptop = {
        id = import ./laptopId;
        shareDefault = true;
      };
      phone = {
        id = import ./phoneId;
        shareDefault = false;
      };
    };
  };
}
