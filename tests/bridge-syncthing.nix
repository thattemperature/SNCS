# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, consumerOutputs, ... }:
let
  inherit (inputs.sncs) lib;
  # Use the actual registrations, replacing only private inputs and the
  # third-party dependency. No secret contents or private IDs are needed.
  provider =
    consumerOutputs "provider.nix"
      {
        agenix.homeManagerModules.default = throw "agenix belongs on the parent";
        agenix.nixosModules.default = { lib, ... }: {
          options.age.secrets = lib.mkOption {
            type = lib.types.attrsOf (
              lib.types.submodule (
                { name, ... }: {
                  options.file = lib.mkOption { type = lib.types.path; };
                  options.path = lib.mkOption {
                    type = lib.types.str;
                    default = "/run/test/${name}";
                  };
                }
              )
            );
          };
        };
      }
      [
        ../examples/interfaces/source-syncthing-private.nix
        ../examples/interfaces/source-syncthing-secrets.nix
        ../examples/interfaces/source-personal-information.nix
        ../examples/native-modules/source-agenix.nix
        ../examples/features/source-agenix-syncthing.nix
        ../examples/features/source-syncthing.nix
        ../examples/features/source-personal.nix
        ../examples/features/source-host-laptop.nix
        ../examples/features/source-basic-settings.nix
        ../examples/features/source-cli-tools.nix
        ../examples/features/source-home-thattemperature.nix
        (lib.mkFeature {
          name = "syncthing-peers";
          extends = [ "syncthing-private" ];
          extendModule = _: {
            syncthing-private.peers.peer = {
              id = "fixture-id";
              shareDefault = true;
            };
          };
        })
      ];
  account = lib.mkFeature {
    name = "account";
    nativeWrites = [ "users" ];
    nixosModule = _: { users.users.thattemperature.isNormalUser = true; };
  };
  # Add the account to the example parent without copying its feature list.
  laptop =
    (builtins.head (
      (import ../examples/hosts/source-laptop.nix { inherit inputs; }).sncs.localRegistrations.hosts
    )).declaration;
  configurations =
    (consumerOutputs "laptop.nix" { } [
      ../examples/bridges/source-thattemperature.nix
      ../examples/hosts/source-home-manager.nix
      account
      (lib.mkHost (laptop // { features = laptop.features ++ [ "account" ]; }))
      (lib.mkHost {
        name = "server";
        class = "nixos";
        features = [
          "host-laptop"
          "basic-settings"
          "thattemperature-personal"
          "syncthing-peers"
          "agenix-syncthing"
          "syncthing"
        ];
      })
      {
        sncs.providers = [ provider.sncs ];
        sncs.nixosConfigurations.laptop.host = "laptop";
        sncs.nixosConfigurations.server.host = "server";
      }
    ]).nixosConfigurations;
  check =
    cfg:
    cfg.enable
    && cfg.key == "/run/test/syncthing-key"
    && cfg.cert == "/run/test/syncthing-cert"
    && cfg.settings.devices.peer.id == "fixture-id"
    && cfg.settings.folders.default.devices == [ "peer" ];
in
{
  tests = {
    syncthingEmbedded =
      let
        parent = configurations.laptop.config;
        user = parent.home-manager.users.thattemperature;
        cfg = user.services.syncthing;
      in
      check cfg
      && !parent.services.syncthing.enable
      && !(user ? age)
      && !(user ? sncs.inputs.syncthing-secrets)
      && cfg.guiCredentials.username == "thattemperature"
      && cfg.guiCredentials.passwordFile == "/run/test/syncthing-gui-password";
    syncthingSystem =
      let
        cfg = configurations.server.config.services.syncthing;
      in
      check cfg
      && cfg.settings.gui.user == "thattemperature"
      && cfg.guiPasswordFile == "/run/test/syncthing-gui-password"
      && !(configurations.server.options ? home-manager);
  };
}
