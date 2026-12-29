# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkInterface {

  name = "syncthing-secrets";

  inputs =
    let
      runtimeFile = inputs.sncs.lib.types.externalPath;
    in
    {
      key.type = runtimeFile;
      cert.type = runtimeFile;
      gui-password.type = runtimeFile;
    };

  outputs =
    let
      runtimeFile = inputs.sncs.lib.types.externalPath;
    in
    {
      key = {
        type = runtimeFile;
        value = data: data.key;
      };
      cert = {
        type = runtimeFile;
        value = data: data.cert;
      };
      gui-password = {
        type = runtimeFile;
        value = data: data.gui-password;
      };
    };

}
