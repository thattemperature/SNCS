# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "syncthing";

  requires = [
    "personal-information"
    "syncthing-private"
    "syncthing-secrets"
  ];
  nativeWrites = [ "services" ];

  commonModule = requires: {
    services.syncthing = {
      enable = true;
      key = requires.syncthing-secrets.key;
      cert = requires.syncthing-secrets.cert;
      settings = {
        devices = requires.syncthing-private.devices;
        folders.default = {
          label = "Default Folder";
          id = "default";
          path = "~/Sync/Default";
          devices = requires.syncthing-private.default-folder-devices;
        };
      };
    };
  };

  nixosModule = requires: {
    services.syncthing = {
      settings.gui.user = requires.personal-information.primary-name;
      guiPasswordFile = requires.syncthing-secrets.gui-password;
    };
  };

  homeManagerModule = requires: {
    services.syncthing.guiCredentials = {
      username = requires.personal-information.primary-name;
      passwordFile = requires.syncthing-secrets.gui-password;
    };
  };

}
