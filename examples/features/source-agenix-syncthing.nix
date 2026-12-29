# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

# Register agenix in this flake (see ../native-modules/source-agenix.nix).
# Provide key.age, cert.age and gui-password.age alongside this module.
# These encrypted files are not included in the example.
# On NixOS, set age.secrets.<name>.owner for the Syncthing account or receiving user.
# The bridge example runs this provider on NixOS and forwards its paths.

{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "agenix-syncthing";

  nativeImports = [ "agenix" ];
  nativeRequires = [ "age" ];
  nativeWrites = [ "age" ];
  extends = [ "syncthing-secrets" ];

  commonModule = _: {
    age.secrets = {
      syncthing-key.file = ./key.age;
      syncthing-cert.file = ./cert.age;
      syncthing-gui-password.file = ./gui-password.age;
    };
  };

  # Use the final paths, including any host overrides.
  extendModule = requires: {
    syncthing-secrets = {
      key = requires.age.secrets.syncthing-key.path;
      cert = requires.age.secrets.syncthing-cert.path;
      gui-password = requires.age.secrets.syncthing-gui-password.path;
    };
  };
}
