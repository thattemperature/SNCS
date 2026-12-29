# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, evalConsumer, ... }:
let
  inherit (inputs) sncs;
  evaluate = evalConsumer "registration-test" { };

  fromFile = file: records: {
    _file = file;
    sncs.localRegistrations = records;
  };
  mergedRecords = modules: (evaluate modules).config.sncs.registrations;

  selectFeature =
    record:
    (evaluate [
      (fromFile "direct.nix" { features = [ record ]; })
      (sncs.lib.mkHost (host.declaration // { features = [ record.name ]; }))
      { sncs.nixosConfigurations.demo.host = host.name; }
    ]).config.flake.nixosConfigurations.demo;

  catalog = file: records: (evaluate [ (fromFile file records) ]).config.sncs.catalog;
  checkHosts = records: builtins.attrNames (catalog "malformed.nix" { hosts = records; }).host;
  checkFeatures =
    records: builtins.attrNames (catalog "malformed.nix" { features = records; }).feature;

  host = {
    name = "machine";
    declaration = {
      name = "machine";
      class = "nixos";
      features = [ ];
    };
  };
  feature = {
    name = "test";
    declaration.name = "test";
  };
  checkDeclaration =
    fields: checkFeatures [ (feature // { declaration = feature.declaration // fields; }) ];
  selectDeclaration =
    fields: selectFeature (feature // { declaration = feature.declaration // fields; });
in
{
  tests = {
    # The schema must be discoverable without constructing a single record.
    registrationSchemas =
      let
        inherit ((evaluate [ ]).options.sncs) localRegistrations providers;
        fields = option: (option.type.getSubOptions [ ]).declaration.type.getSubOptions [ ];
        checkSchema =
          option:
          let
            lists = option.type.getSubOptions [ ];
            hostFields = fields lists.hosts;
            featureFields = fields lists.features;
            interfaceFields = fields lists.interfaces;
            nativeFields = fields lists.nativeModules;
            bridgeFields = fields lists.bridges;
          in
          hostFields ? class
          && hostFields ? features
          && !(hostFields ? nativeWrites)
          && featureFields ? nativeWrites
          && featureFields ? commonModule
          && featureFields ? requires
          && featureFields ? extends
          && featureFields ? nativeImports
          && featureFields ? extendModule
          && !(featureFields ? class)
          && interfaceFields ? inputs
          && interfaceFields ? outputs
          && !(interfaceFields ? nativeWrites)
          && bridgeFields ? host
          && bridgeFields ? user
          && bridgeFields ? forward
          && !(bridgeFields ? nativeWrites)
          && nativeFields ? nixosModule
          && nativeFields ? homeManagerModule
          && !(nativeFields ? commonModule);
      in
      checkSchema localRegistrations && checkSchema providers;

    # A provider may export its records without ever demanding the catalog.
    invalidLocalExport =
      let
        outputs =
          (evaluate [
            (fromFile "export.nix" {
              features = [
                (
                  feature
                  // {
                    declaration = {
                      name = "test";
                      nativeWrites = [ "sncs" ];
                    };
                  }
                )
              ];
            })
          ]).config.flake;
      in
      (builtins.head outputs.sncs.features).name;
    emptyRegistrations =
      let
        records = mergedRecords [ ];
      in
      records.hosts == [ ]
      && records.features == [ ]
      && records.interfaces == [ ]
      && records.nativeModules == [ ]
      && records.bridges == [ ];
    hostInFeatureList = checkFeatures [ host ];
    featureInHostList = checkHosts [ feature ];
    duplicateFeatures =
      let
        outputs =
          (evaluate [
            (fromFile "first.nix" { features = [ feature ]; })
            (fromFile "second.nix" { features = [ feature ]; })
          ]).config.flake;
      in
      builtins.attrNames outputs.nixosConfigurations;

    separateRegistrations =
      let
        records = mergedRecords [
          (sncs.lib.mkHost host.declaration)
          (sncs.lib.mkFeature feature.declaration)
        ];
      in
      map (entry: entry.name) records.hosts == [ host.name ]
      && map (entry: entry.name) records.features == [ feature.name ]
      && !(builtins.head records.hosts ? kind)
      && !(builtins.head records.features ? kind);

    customFeatureFactory =
      (selectFeature {
        inherit (feature) name;
        declaration = feature.declaration // {
          nativeWrites = [ ];
        };
        mkModule = _: { ... }: {
          config = {
            nixpkgs.hostPlatform = "x86_64-linux";
            networking.hostName = "unguarded";
          };
        };
      }).config.networking.hostName;
    directBlocked =
      (selectDeclaration {
        nativeWrites = [ "image" ];
        nixosModule = _: throw "callback evaluated before permissions";
      }).class;
    directUndeclaredWrite =
      (selectDeclaration {
        nixosModule = _: { networking.hostName = "unguarded"; };
      }).config.networking.hostName;
    directFeature =
      let
        system = selectDeclaration {
          nativeWrites = [
            "nixpkgs"
            "networking"
          ];
          nixosModule = _: {
            nixpkgs.hostPlatform = "x86_64-linux";
            networking.hostName = "guarded";
          };
        };
      in
      system.config.networking.hostName == "guarded"
      && builtins.elem "direct.nix" system.options.networking.hostName.files;
    nameNamespaces =
      let
        shared = feature // {
          name = host.name;
          declaration.name = host.name;
        };
        entries = catalog "shared.nix" {
          hosts = [ host ];
          features = [ shared ];
          interfaces = [ shared ];
          nativeModules = [
            {
              inherit (host) name;
              declaration = {
                inherit (host) name;
                nixosModule = throw "unused native module";
              };
            }
          ];
        };
      in
      entries.host.machine.declaration.class == "nixos"
      && entries.feature.machine.declaration.nativeWrites == [ ]
      && entries.interface.machine.declaration.outputs == { }
      && entries.nativeModule.machine.name == "machine";
    duplicateOneDefinition = checkHosts [
      host
      host
    ];
    normalizedDefaults =
      let
        normalized =
          builtins.head
            (mergedRecords [ (fromFile "defaults.nix" { features = [ feature ]; }) ]).features;
        declaration = normalized.declaration;
      in
      declaration.nativeWrites == [ ]
      && declaration.requires == [ ]
      && declaration.extends == [ ]
      && declaration.nativeImports == [ ]
      && declaration.extendModule { } == { }
      && declaration.nativeRequires == [ ]
      && declaration.specialRequires == [ ]
      && builtins.isFunction declaration.commonModule
      && !(normalized ? mkModule);
    recordLocations =
      let
        records = mergedRecords [
          (fromFile "alpha.nix" { hosts = [ host ]; })
          (fromFile "beta.nix" { features = [ feature ]; })
        ];
      in
      (builtins.head records.hosts).file == "alpha.nix"
      && (builtins.head records.features).file == "beta.nix";
    functionRegistration = checkFeatures [ (_: feature) ];
    functionDeclaration = checkFeatures [ (feature // { declaration = (_: feature.declaration); }) ];
    moduleSyntaxRegistration = checkFeatures [
      (
        feature
        // {
          _module.check = false;
          extra = true;
        }
      )
    ];
    moduleSyntaxDeclaration = checkDeclaration {
      _module.check = false;
      typo = true;
    };
    lazyDirectCallback =
      (selectDeclaration {
        commonModule = _: throw "callback evaluated during selection";
      }).class == "nixos";
    emptyHostFeatures =
      let
        entries = catalog "defaults.nix" {
          hosts = [ (host // { declaration = removeAttrs host.declaration [ "features" ]; }) ];
        };
      in
      entries.host.machine.declaration.features == [ ];
    unselectedBlockedRead = checkDeclaration {
      nativeRequires = [ "_module" ];
      nativeWrites = [ "_module" ];
    };
    unselectedPermissionFailure = checkDeclaration { nativeRequires = [ "networking" ]; };
    injectedSource = checkFeatures [ (feature // { file = "fake.nix"; }) ];
    nameMismatch = checkFeatures [ (feature // { name = "alias"; }) ];
    missingDeclarationName = checkFeatures [ (feature // { declaration = { }; }) ];
    wrongDeclarationCallback = checkDeclaration { commonModule = { }; };
    wrongDeclarationList = checkDeclaration { nativeWrites = "networking"; };
    unknownDeclarationField = checkDeclaration { typo = true; };
    nonFunctionFactory = checkFeatures [ (feature // { mkModule = { }; }) ];
    unknownRegistrationField = checkFeatures [ (feature // { extra = true; }) ];
    emptyRegistrationName = checkFeatures [ (feature // { name = ""; }) ];
    missingRegistrationName = checkHosts [ (removeAttrs host [ "name" ]) ];
    legacyKind = checkFeatures [ (feature // { kind = "feature"; }) ];
    invalidRegisteredClass = checkHosts [
      (
        host
        // {
          declaration = host.declaration // {
            class = "darwin";
          };
        }
      )
    ];
    hostFactory = checkHosts [ (host // { mkModule = _: { }; }) ];
  };
}
