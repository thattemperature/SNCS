# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, ... }:

{

  sncsInternal.helpers = {

    homeManagerIntegration =
      bridges:
      { config, lib, ... }:
      let
        # Services and profiles use the final login, not the users.users key.
        declarations = map (record: record.declaration) bridges;
        username = bridge: config.users.users.${bridge.user}.name;
        byUsername = lib.groupBy username declarations;
        checkUsername = login: bindings: {
          assertion = builtins.length bindings == 1;
          message = "SNCS: duplicate username ${login} for bridges ${
            lib.concatMapStringsSep ", " (bridge: bridge.name) bindings
          }";
        };
      in
      {
        _file = "SNCS Home Manager integration";
        imports = [ inputs.home-manager.nixosModules.home-manager ];
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        assertions = lib.mapAttrsToList checkUsername byUsername;
      };

    mkBridgeModule =
      bridge: modules:

      { config, ... }:

      let

        account = config.users.users.${bridge.user};
        home = config.home-manager.users.${bridge.user}.home;

      in

      {
        home-manager.users.${bridge.user}.imports = modules;
        assertions = [
          {
            assertion =
              home.username == account.name && home.homeDirectory == account.home && home.uid == account.uid;
            message = "SNCS: bridge ${bridge.name} must match the username, home directory and UID of user ${bridge.user}";
          }
        ];
      };
  };

}
