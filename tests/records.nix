# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, evalConsumer, ... }:
let
  inherit (inputs.sncs) lib;
  host = {
    name = "box";
    class = "nixos";
  };
  # The first merge removes the override. No residual condition may
  # carry an unchecked record into a second submodule merge.
  nested =
    value:
    lib.mkForce (
      lib.mkIf true (
        value
        // {
          _module.check = false;
          typo = true;
        }
      )
    );
  consumer = modules: (evalConsumer "records.nix" { } modules).config;
  request = {
    host = "tools";
    system = "x86_64-linux";
  };
in
{
  tests = {
    # Only the outer declaration must be plain. Its fields still use Nix merging.
    hostFieldDefault =
      let
        registered = lib.mkHost (host // { name = lib.mkDefault "box"; });
        record = builtins.head registered.sncs.localRegistrations.hosts;
      in
      record.name == "box" && record.declaration.name == "box";
    wrappedHost = builtins.isAttrs (lib.mkHost (lib.mkForce host));
    wrappedFeature = builtins.isAttrs (lib.mkFeature (lib.mkIf true { name = "feature"; }));
    wrappedInterface = builtins.isAttrs (lib.mkInterface (lib.mkMerge [ { name = "api"; } ]));
    wrappedNative = builtins.isAttrs (
      lib.mkNativeModule (
        lib.mkDefault {
          name = "driver";
          nixosModule = { };
        }
      )
    );
    wrappedBridge = builtins.isAttrs (
      lib.mkBridge (
        lib.mkIf true {
          name = "link";
          host = "tools";
          user = "alice";
        }
      )
    );
    nestedHost = builtins.isAttrs (lib.mkHost (nested host));
    nestedProvider =
      builtins.attrNames
        (consumer [
          {
            sncs.providers = [
              {
                hosts = [
                  {
                    inherit (host) name;
                    declaration = nested host;
                    file = "remote.nix";
                  }
                ];
              }
            ];
          }
        ]).flake.nixosConfigurations;
    nestedLocal =
      builtins.attrNames
        (consumer [
          {
            sncs.localRegistrations.hosts = [
              {
                inherit (host) name;
                declaration = nested host;
              }
            ];
          }
        ]).flake.nixosConfigurations;
    nestedNixosRequest =
      (consumer [ { sncs.nixosConfigurations.demo = nested { host = "box"; }; } ])
      .sncs.nixosConfigurations.demo.host;
    nestedHomeRequest =
      (consumer [ { sncs.homeConfigurations.demo = nested request; } ]).sncs.homeConfigurations.demo.host;
    splitHomeRequest =
      (consumer [
        { sncs.homeConfigurations.demo = lib.mkIf true (lib.mkForce { host = "tools"; }); }
        { sncs.homeConfigurations.demo = lib.mkForce { system = request.system; }; }
      ]).sncs.homeConfigurations.demo == request;
  };
}
