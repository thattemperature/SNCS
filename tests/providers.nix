# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{
  inputs,
  evalConsumer,
  consumerOutputs,
  ...
}:

let
  inherit (inputs) sncs;

  a = consumerOutputs "A" { marker = "provider"; } [
    ../examples/features/source-host-laptop.nix
    (
      { inputs, ... }:
      inputs.sncs.lib.mkFeature {
        name = "domain";
        nativeWrites = [ "networking" ];
        nixosModule = _: { networking.domain = inputs.marker; };
      }
    )
  ];

  host = sncs.lib.mkHost {
    name = "work";
    class = "nixos";
    features = [
      "host-laptop"
      "domain"
    ];
  };
  request.sncs.nixosConfigurations.demo.host = "work";

  b =
    consumerOutputs "B.nix"
      {
        inherit a;
        marker = "consumer";
      }
      [
        host
        request
        ({ inputs, ... }: { sncs.providers = [ inputs.a.sncs ]; })
      ];

  # C has both inputs even when it only opts in to B.
  publish =
    select:
    (consumerOutputs "C" { inherit a b; } [
      request
      ({ inputs, ... }: { sncs.providers = select inputs; })
    ]).nixosConfigurations.demo;

  inspect =
    extra:
    evalConsumer "C.nix" { } [
      (sncs.lib.mkFeature { name = "local"; })
      {
        sncs.providers = [
          a.sncs
          b.sncs
        ];
      }
      extra
    ];
  combined = inspect { };

  providerCatalog =
    providers: (evalConsumer "consumer" { } [ { sncs.providers = providers; } ]).config.sncs.catalog;

  record = {
    name = "remote";
    file = "remote.nix";
    declaration.name = "remote";
  };
  checkDeclaration = fields: checkRecord (record // { declaration = record.declaration // fields; });
  checkRecord = entry: builtins.attrNames (providerCatalog [ { features = [ entry ]; } ]).feature;
in
{
  tests = {
    # All views can be inspected without publishing a configuration.
    combinedRegistrations =
      let
        inherit (combined.config.sncs) localRegistrations registrations;
        names = map (r: r.name);
      in
      names registrations.hosts == [ "work" ]
      && names registrations.features == [ "local" ] ++ names a.sncs.features
      && localRegistrations.hosts == [ ]
      && names localRegistrations.features == [ "local" ]
      && map (r: r.file) registrations.features == [ "C.nix" ] ++ map (r: r.file) a.sncs.features;

    sharedCatalog =
      let
        inherit (combined.config.sncs) catalog;
      in
      catalog.host.work.file == "B.nix"
      && catalog.feature.local.file == "C.nix"
      && catalog.feature.domain.file == "A"
      &&
        builtins.attrNames combined.config.flake.sncs == [
          "bridges"
          "features"
          "hosts"
          "interfaces"
          "nativeModules"
        ]
      && !(combined.config.flake ? catalog);

    overrideRegistrations =
      (inspect { sncs.registrations.hosts = [ ]; }).config.sncs.registrations.hosts;
    overrideCatalog = (inspect { sncs.catalog = { }; }).config.sncs.catalog.host;

    providerLocalOnly = map (entry: entry.name) b.sncs.hosts == [ "work" ] && b.sncs.features == [ ];
    explicitProviders =
      (publish (inputs: [
        inputs.a.sncs
        inputs.b.sncs
      ])).config.networking.domain == "provider";
    missingProvider = (publish (inputs: [ inputs.b.sncs ])).class;
    duplicateProviders =
      builtins.attrNames
        (providerCatalog [
          a.sncs
          (consumerOutputs "other.nix" { } [
            (sncs.lib.mkFeature { name = "host-laptop"; })
          ]).sncs
        ]).feature;
    duplicateLocalHost =
      builtins.attrNames
        (consumerOutputs "local.nix" { } [
          host
          { sncs.providers = [ b.sncs ]; }
        ]).nixosConfigurations;

    # Even unselected records from another flake must obey our rules.
    providerBlocked = checkDeclaration { nativeWrites = [ "_module" ]; };
    providerNameMismatch = checkRecord (record // { name = "wrong"; });
    providerFactory = checkRecord (record // { mkModule = _: { }; });
    providerMissingFile = checkRecord (removeAttrs record [ "file" ]);
    emptyProvider =
      let
        entries = providerCatalog [ { } ];
      in
      entries.host == { }
      && entries.feature == { }
      && entries.interface == { }
      && entries.nativeModule == { };
    partialProviders =
      (publish (inputs: [
        { inherit (inputs.a.sncs) features; }
        { inherit (inputs.b.sncs) hosts; }
      ])).config.networking.domain == "provider";
    providerUnknownField = builtins.attrNames (providerCatalog [ { featurs = [ ]; } ]);
    providerMalformedDeclaration = checkDeclaration { nixosModule = "not a function"; };
    providerHostMismatch =
      builtins.attrNames
        (providerCatalog [
          (
            b.sncs
            // {
              hosts = [ ((builtins.head b.sncs.hosts) // { name = "wrong"; }) ];
            }
          )
        ]).host;
    providerLazyCallback =
      checkDeclaration { nixosModule = _: throw "unselected callback executed"; } == [ "remote" ];
    providerUndeclaredWrite =
      let
        bad = consumerOutputs "bad.nix" { } [
          (sncs.lib.mkFeature {
            name = "domain";
            nixosModule = _: { networking.domain = "undeclared"; };
          })
          ../examples/features/source-host-laptop.nix
        ];
      in
      (consumerOutputs "consumer" { } [
        host
        request
        { sncs.providers = [ bad.sncs ]; }
      ]).nixosConfigurations.demo.config.networking.domain;

    providerPublication =
      let
        system = b.nixosConfigurations.demo;
      in
      system.config.networking.hostName == "laptop"
      && system.config.networking.domain == "provider"
      && builtins.any (sncs.lib.hasSuffix "/examples/features/source-host-laptop.nix") system.options.networking.hostName.files;

    providerExport =
      builtins.attrNames a.sncs == [
        "bridges"
        "features"
        "hosts"
        "interfaces"
        "nativeModules"
      ]
      && a.sncs.hosts == [ ]
      && a.sncs.interfaces == [ ]
      && a.sncs.nativeModules == [ ]
      && a.sncs.bridges == [ ]
      &&
        builtins.sort builtins.lessThan (map (record: record.name) a.sncs.features) == [
          "domain"
          "host-laptop"
        ]
      && a.nixosConfigurations == { };
  };
}
