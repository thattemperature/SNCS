# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkInterface {

  name = "syncthing-private";

  inputs.peers.type =
    let
      inherit (inputs.sncs) lib;
    in
    lib.types.attrsOf (
      lib.types.submodule {
        options = {
          id = lib.mkOption { type = lib.types.str; };
          shareDefault = lib.mkOption { type = lib.types.bool; };
        };
      }
    );

  outputs =
    let
      inherit (inputs.sncs) lib;
    in
    {
      devices = {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options.id = lib.mkOption { type = lib.types.str; };
          }
        );
        value = data: lib.mapAttrs (_: peer: { inherit (peer) id; }) data.peers;
      };

      # Only share with selected peers. Every name comes from the same device map.
      default-folder-devices = {
        type = lib.types.listOf lib.types.str;
        value = data: builtins.attrNames (lib.filterAttrs (_: peer: peer.shareDefault) data.peers);
      };
    };

}
