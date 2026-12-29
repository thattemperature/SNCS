# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, consumerOutputs, ... }:
let
  inherit (inputs.sncs) lib;

  # Reuse the real provider declaration. The fixture supplies its dependency,
  # not the agenix implementation or any files containing secrets.
  source = consumerOutputs "provider.nix" {
    agenix = {
      nixosModules.default = { lib, pkgs, ... }: {
        options.driver = {
          origin = lib.mkOption { type = lib.types.str; };
          result = lib.mkOption { type = lib.types.str; };
          importsSeen = lib.mkOption { type = lib.types.listOf lib.types.str; };
        };
        config.driver = {
          origin = "provider-${pkgs.stdenv.hostPlatform.system}";
          importsSeen = [ "once" ];
        };
      };
      homeManagerModules.default = throw "forced the other target";
    };
  } [ ../examples/native-modules/source-agenix.nix ];

  publish =
    extraInputs: features: modules:
    (consumerOutputs "consumer.nix" extraInputs (
      [
        ../examples/features/source-host-laptop.nix
        (lib.mkHost {
          name = "box";
          class = "nixos";
          features = [ "host-laptop" ] ++ features;
        })
        { sncs.nixosConfigurations.demo.host = "box"; }
      ]
      ++ modules
    )).nixosConfigurations.demo;

  withDriver =
    client:
    publish
      {
        inherit source;
        agenix.nixosModules.default = throw "used the consumer dependency";
      }
      [ "client" "another" ]
      [
        ({ inputs, ... }: { sncs.providers = [ inputs.source.sncs ]; })
        (lib.mkFeature (
          {
            name = "client";
            nativeImports = [ "agenix" ];
          }
          // client
        ))
        (lib.mkFeature {
          name = "another";
          nativeImports = [ "agenix" ];
        })
      ];

  # Unlike the absolute string below, this is a Nix path. Check both the
  # exported value and what the importing NixOS host actually receives.
  pathProvider = consumerOutputs "path-provider.nix" { } [
    (lib.mkNativeModule {
      name = "from-path";
      nixosModule = ./fixtures/native-module.nix;
    })
  ];

  # Use an actual module file from the pinned Nixpkgs. Selecting the profile,
  # not merely registering it, changes the NixOS documentation default.
  profile =
    requests:
    (publish { }
      [ "profile" ]
      [
        (lib.mkNativeModule {
          name = "minimal";
          nixosModule = inputs.nixpkgs.outPath + "/nixos/modules/profiles/minimal.nix";
          homeManagerModule = 42;
        })
        (lib.mkFeature {
          name = "profile";
          nativeImports = requests;
        })
      ]
    ).config.documentation.enable;

  # Competing values distinguish preserved priorities from plain definitions.
  wrappedNetworking =
    definition:
    let
      provider = consumerOutputs "wrapper-provider.nix" { } [
        (lib.mkNativeModule {
          name = "domain";
          nixosModule.config = definition;
        })
      ];
      consumer =
        publish { }
          [ "client" ]
          [
            { sncs.providers = [ provider.sncs ]; }
            (lib.mkFeature {
              name = "client";
              nativeImports = [ "domain" ];
              nativeWrites = [ "networking" ];
              nixosModule = _: { networking.domain = "client.test"; };
            })
          ];
    in
    consumer.config.networking;

  domain.networking.domain = "provider.test";

  system = withDriver {
    nativeRequires = [ "driver" ];
    nativeWrites = [ "driver" ];
    nixosModule = requires: { driver.result = requires.driver.origin; };
  };
in
{
  tests = {
    nativeConfigForce = (wrappedNetworking (lib.mkForce domain)).domain == "provider.test";
    nativeConfigDefault = (wrappedNetworking (lib.mkDefault domain)).domain == "client.test";
    nativeConfigDisabled = (wrappedNetworking (lib.mkIf false domain)).domain == "client.test";
    nativeConfigMerge =
      let
        networking = wrappedNetworking (
          lib.mkMerge [
            (lib.mkForce domain)
            { networking.search = [ "internal.test" ]; }
          ]
        );
      in
      networking.domain == "provider.test" && networking.search == [ "internal.test" ];
    nativeProfile = profile [ ] && !(profile [ "minimal" ]);
    nativePath =
      let
        record = builtins.head pathProvider.sncs.nativeModules;
        consumer =
          publish { }
            [ "client" ]
            [
              { sncs.providers = [ pathProvider.sncs ]; }
              (lib.mkFeature {
                name = "client";
                nativeImports = [ "from-path" ];
              })
            ];
      in
      builtins.isPath record.declaration.nixosModule
      && consumer.config.networking.domain == "from-path.test";

    nativePublication =
      system.config.driver.result == "provider-x86_64-linux"
      && system.config.driver.importsSeen == [ "once" ];
    nativeProvenance =
      let
        record = builtins.head source.sncs.nativeModules;
      in
      builtins.isFunction record.declaration.nixosModule
      && lib.hasSuffix "/examples/native-modules/source-agenix.nix" record.file
      && builtins.elem record.file system.options.driver.origin.declarations;
    nativeNoImplicitRead =
      (withDriver {
        nativeWrites = [ "networking" ];
        nixosModule = requires: { networking.domain = if requires ? driver then "leaked" else "absent"; };
      }).config.networking.domain == "absent";
    nativeNoImplicitWrite =
      (withDriver { nixosModule = _: { driver.result = "wrong"; }; }).config.driver.result;
  };
}
