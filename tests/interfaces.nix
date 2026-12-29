# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{
  inputs,
  consumerOutputs,
  evalConsumer,
  ...
}:

let
  inherit (inputs.sncs) lib;

  provider = consumerOutputs "provider.nix" { } [
    ../examples/interfaces/source-personal-information.nix
    ../examples/features/source-personal.nix
  ];

  publish =
    extraInputs: features: modules:
    consumerOutputs "consumer.nix" extraInputs (
      [
        ../examples/features/source-host-laptop.nix
        (lib.mkHost {
          name = "machine";
          class = "nixos";
          features = [ "host-laptop" ] ++ features;
        })
        { sncs.nixosConfigurations.demo.host = "machine"; }
      ]
      ++ modules
    );

  consumer =
    publish { inherit provider; }
      [ "domain" "thattemperature-personal" ]
      [
        ({ inputs, ... }: { sncs.providers = [ inputs.provider.sncs ]; })
        (lib.mkFeature {
          name = "domain";
          requires = [ "personal-information" ];
          nativeWrites = [ "networking" ];
          nixosModule = requires: {
            networking.domain = "${requires.personal-information.primary-name}.test";
          };
        })
      ];

  withFeature =
    fields: modules:
    (publish { } [ "test-feature" ] (
      [ (lib.mkFeature ({ name = "test-feature"; } // fields)) ] ++ modules
    )).nixosConfigurations.demo;

  collision =
    name: permissions:
    (withFeature (permissions // { requires = [ name ]; }) [
      (lib.mkInterface { inherit name; })
    ]).config.networking.hostName;

  overlap = {
    name = "both";
    requires = [ "shared" ];
    extends = [
      "other"
      "shared"
    ];
  };

  # Import a raw record so a provider cannot rely on a local constructor check.
  imported =
    category: file: declaration:
    let
      record = {
        inherit file declaration;
        inherit (declaration) name;
      };
    in
    (evalConsumer "importer" { } [
      { sncs.providers = [ { ${category} = [ record ]; } ]; }
    ]).config.sncs.catalog;

  checkFeature = fields: builtins.isAttrs (lib.mkFeature ({ name = "sample"; } // fields));
in
{
  tests = {
    interfacePublication =
      consumer.nixosConfigurations.demo.config.networking.domain == "thattemperature.test";

    interfaceSource =
      let
        interface = builtins.head provider.sncs.interfaces;
        option = consumer.nixosConfigurations.demo.options.sncs.outputs.personal-information.primary-name;
      in
      consumer.sncs.interfaces == [ ]
      && lib.hasSuffix "/examples/interfaces/source-personal-information.nix" interface.file
      && builtins.elem interface.file option.declarations;

    duplicateInterface =
      builtins.attrNames
        (consumerOutputs "duplicate.nix" { } [
          (lib.mkInterface { name = "personal-information"; })
          { sncs.providers = [ provider.sncs ]; }
        ]).nixosConfigurations;

    # The entire catalog must be checked even when only the host index is read.
    badImportedInterface =
      builtins.attrNames
        (imported "interfaces" "unselected.nix" {
          name = "unselected";
          outputs.message = {
            type = lib.types.str;
            value = "not a function";
          };
        }).host;

    # Registering the peer submodule type must not force its required id.
    submoduleInterface =
      let
        source = consumerOutputs "peer-provider" { } [
          ../examples/interfaces/source-syncthing-private.nix
        ];
        system =
          publish { }
            [ "peers" "client" ]
            [
              { sncs.providers = [ source.sncs ]; }
              (lib.mkFeature {
                name = "peers";
                extends = [ "syncthing-private" ];
                extendModule = _: {
                  syncthing-private.peers.work = {
                    id = "fixture";
                    shareDefault = true;
                  };
                };
              })
              (lib.mkFeature {
                name = "client";
                requires = [ "syncthing-private" ];
              })
            ];
        result = system.nixosConfigurations.demo.config.sncs.outputs.syncthing-private;
      in
      result.devices.work.id == "fixture" && result.default-folder-devices == [ "work" ];

    badInterfaceType = builtins.isAttrs (
      lib.mkInterface {
        name = "invalid";
        inputs.field.type = "str";
      }
    );
    missingOutputFunction = builtins.isAttrs (
      lib.mkInterface {
        name = "invalid";
        outputs.message.type = lib.types.str;
      }
    );
    overlappingInterfaces = builtins.isAttrs (lib.mkFeature overlap);
    providerOverlap = builtins.attrNames (imported "features" "both.nix" overlap).feature;
    emptyRequirement = checkFeature { requires = [ "" ]; };
    badExtendModule = checkFeature { extendModule = { }; };
    badExtension = checkFeature { extends = [ { } ]; };
    interfaceSpecialCollision = collision "lib" { specialRequires = [ "lib" ]; };
    interfaceNativeCollision = collision "networking" {
      nativeRequires = [ "networking" ];
      nativeWrites = [ "networking" ];
    };

    unselectedRequirement =
      (withFeature { } [
        (lib.mkFeature {
          name = "unused";
          requires = [ "not-registered" ];
        })
      ]).class == "nixos";
    # Registration order must not decide which requester appears in the error.
    firstInterfaceRequester =
      let
        require =
          name:
          lib.mkFeature {
            inherit name;
            requires = [ "unavailable" ];
          };
        system = publish { } [ "zulu" "alpha" ] [ (require "alpha") (require "zulu") ];
      in
      system.nixosConfigurations.demo.class;
    firstMissingInterface =
      (withFeature {
        requires = [
          "zulu"
          "alpha"
        ];
      } [ ]).class;
    unknownInterface =
      (withFeature {
        requires = [ "missing-interface" ];
        nixosModule = _: throw "callback invoked before interface lookup";
      } [ ]).class;
    undeclaredContribution =
      (withFeature {
        extendModule = _: { personal-information.primary-name = "wrong"; };
      } [ ../examples/interfaces/source-personal-information.nix ]).config.networking.hostName;
  };
}
