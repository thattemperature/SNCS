{ inputs, evalConsumer, ... }:
let
  inherit (inputs) sncs flake-parts;
  inherit (sncs) lib;
  evaluate =
    imports:
    let
      evaluation =
        flake-parts.lib.evalFlakeModule
          {
            inputs = sncs.inputs // {
              self = evaluation.config.flake;
            };
            moduleLocation = "SNCS authoring fixture";
          }
          {
            inherit imports;
            systems = [ ];
          };
    in
    evaluation.config;

  # flake is a submodule. Inspect its schema, not just the output values.
  hasModules =
    modules:
    let
      consumer = evalConsumer "adapter.nix" { } modules;
    in
    (consumer.options.flake.type.getSubOptions [ "flake" ]) ? modules;

  machine = {
    name = "example";
    class = "nixos";
  };

  # Share the requests, but check selection and native emission separately.
  orderHost = machine // {
    features = [
      "b"
      "a"
      "b"
    ];
  };
  orderFeature =
    name:
    let
      registration = lib.mkFeature {
        inherit name;
        nixosModule = _: throw "assembly invoked a callback";
      };
    in
    (builtins.head registration.sncs.localRegistrations.features) // { file = "${name}.nix"; };
  orderCatalog.feature = {
    a = orderFeature "a";
    b = orderFeature "b";
  };

  extended = evaluate [
    ../src
    { flake.lib.testConstructor = x: x; }
    { flake.lib.testMember = "direct"; }
  ];

  # Test the constructors in isolation without the default exports.
  contribution =
    leaf:
    let
      result = evaluate [
        ../src/options
        ../src/types
        ../src/lib/composition
        ../src/var
        leaf
      ];
    in
    result.flake.lib;
in
{
  tests = {
    # Each leaf declares the options it consumes, without its siblings.
    nixosLeaf =
      let
        provider = evaluate [
          flake-parts.flakeModules.flakeModules
          ../src/options/internal.nix
          ../src/types/name.nix
          ../src/compose/nixos.nix
        ];
        consumer = evaluate [
          provider.flake.flakeModules.default
          { sncs.nixosConfigurations.demo.host = "laptop"; }
        ];
      in
      !(provider ? sncs) && consumer.sncs.nixosConfigurations.demo.host == "laptop";

    registrationsLeaf =
      let
        provider = evaluate [
          flake-parts.flakeModules.flakeModules
          ../src/options
          ../src/types
          ../src/lib/composition
          ../src/var
          ../src/compose/registrations.nix
        ];
        adapter = provider.flake.flakeModules.default;
        source = evaluate [
          adapter
          (lib.mkFeature { name = "shared"; })
        ];
        consumer = evaluate [
          adapter
          (lib.mkHost {
            name = "local";
            class = "nixos";
          })
          { sncs.providers = [ source.flake.sncs ]; }
        ];
      in
      map (record: record.name) consumer.sncs.registrations.features == [ "shared" ]
      && map (record: record.name) consumer.flake.sncs.hosts == [ "local" ]
      && consumer.flake.sncs.features == [ ];

    # The adapter belongs to SNCS, but its options belong to consumers.
    consumerOptions =
      let
        consumer =
          flake-parts.lib.evalFlakeModule
            {
              inputs = {
                self = consumer.config.flake;
              };
              moduleLocation = "consumer without SNCS inputs";
            }
            {
              imports = [ extended.flake.flakeModules.default ];
              systems = [ ];
            };
      in
      !(extended ? sncs)
      && !(consumer.options ? sncsInternal)
      && consumer.config.sncs.nixosConfigurations == { }
      && consumer.config.sncs.registrations.hosts == [ ]
      && consumer.config.sncs.registrations.features == [ ]
      && consumer.config.sncs.registrations.interfaces == [ ];

    noImplicitModules = !(hasModules [ ]);
    explicitModules = hasModules [ flake-parts.flakeModules.modules ];

    hostLeaf =
      let
        members = contribution ../src/lib/constructors/host.nix;
        machine = {
          name = "test";
          class = "nixos";
          features = [ ];
        };
      in
      builtins.attrNames members == [ "mkHost" ]
      && (builtins.head (members.mkHost machine).sncs.localRegistrations.hosts).declaration == machine;
    featureLeaf =
      let
        members = contribution ../src/lib/constructors/feature.nix;
        registration =
          builtins.head
            (members.mkFeature { name = "sample"; }).sncs.localRegistrations.features;
      in
      builtins.attrNames members == [ "mkFeature" ]
      && registration.declaration.name == "sample"
      && !(registration ? mkModule);
    interfaceLeaf =
      let
        members = contribution ../src/lib/constructors/interface.nix;
        registration =
          builtins.head
            (members.mkInterface { name = "sample"; }).sncs.localRegistrations.interfaces;
      in
      builtins.attrNames members == [ "mkInterface" ]
      && registration.name == "sample"
      &&
        registration.declaration == {
          name = "sample";
          inputs = { };
          outputs = { };
        };

    privateHelpers =
      let
        helpers = extended.sncsInternal.helpers;
      in
      builtins.isFunction helpers.buildCatalog
      && builtins.isFunction helpers.resolveHostFeatures
      && builtins.isFunction helpers.mkTargetFeatureModule
      && builtins.isFunction helpers.mkLocalInterfaceModule
      && !(extended.flake.lib ? mkLocalInterfaceModule)
      && !(extended.flake ? sncsInternal)
      && !(extended.flake.lib ? buildCatalog);

    mergedLibrary =
      let
        members = extended.flake.lib;
      in
      members.testMember == "direct"
      && members.testConstructor "example" == "example"
      && builtins.isFunction members.mkHost
      && builtins.isFunction members.mkFeature
      && builtins.isFunction members.mkInterface
      && members.types.str.check "data";

    lazyLibrary =
      let
        provider = evaluate [
          ../src
          { flake.lib.unused = throw "unused library member forced"; }
        ];
      in
      provider.flake.lib ? unused && provider.flake.lib.types.str.check "ok";

    # Duplicate members fail on access, not when enumerating the library.
    libraryEnumeration =
      let
        members =
          (evaluate [
            ../src
            { flake.lib.mkHost = null; }
          ]).flake.lib;
      in
      builtins.elem "mkHost" (builtins.attrNames members) && builtins.isFunction members.mkFeature;
    featureCollision =
      (evaluate [
        ../src
        { flake.lib.mkFeature = null; }
      ]).flake.lib.mkFeature;
    hostCollision =
      (evaluate [
        ../src
        { flake.lib.mkHost = null; }
      ]).flake.lib.mkHost;

    # Exercise constructors, functions and data through the public library.
    library =
      !(sncs ? mkLib)
      && builtins.isFunction lib.mkHost
      && builtins.isFunction lib.mkFeature
      && builtins.isFunction lib.mkInterface
      && lib.types.str.check "sncs"
      &&
        lib.unique [
          "a"
          "a"
        ] == [ "a" ];

    # Constructor validation must run before callers inspect a registration.
    invalidHost = builtins.isAttrs (
      lib.mkHost (
        machine
        // {
          features = [
            "a"
            ""
          ];
        }
      )
    );
    invalidClass = builtins.isAttrs (lib.mkHost (machine // { class = "darwin"; }));
    emptyName = builtins.isAttrs (lib.mkHost (machine // { name = ""; }));
    unrecognizedField = builtins.isAttrs (
      lib.mkFeature {
        name = "typo";
        nativeWrite = [ "services" ];
      }
    );
    invalidDeclaration = builtins.isAttrs (
      lib.mkFeature {
        name = "test";
        nativeWrites = [
          "networking"
          { }
        ];
      }
    );
    invalidCallback = builtins.isAttrs (
      lib.mkFeature {
        name = "test";
        nixosModule = { };
      }
    );
    invalidFeatureName = builtins.isAttrs (lib.mkFeature { name = ""; });

    invalidSpecial = builtins.isAttrs (
      lib.mkFeature {
        name = "unsafe";
        specialRequires = [ "config" ];
      }
    );
    noReadPermission = builtins.isAttrs (
      lib.mkFeature {
        name = "unmatched";
        nativeRequires = [ "networking" ];
      }
    );

    blockedUnused = builtins.isAttrs (
      lib.mkFeature {
        name = "forbidden";
        nativeWrites = [ "_module" ];
      }
    );

    # Narrow the class list in this fixture to catch a hardcoded host enum.
    restrictedHostClass =
      let
        provider = evaluate [
          ../src
          { sncsInternal.var.supportedTargetClasses = lib.mkForce [ "nixos" ]; }
        ];
      in
      builtins.isAttrs (
        provider.flake.lib.mkHost {
          name = "home";
          class = "homeManager";
        }
      );

    # An extra Home Manager restriction must be read at assembly time.
    targetSpecificRoot =
      let
        provider = evaluate [
          ../src
          {
            sncsInternal.var.blockedNativeRoots = lib.mkForce {
              common = [ ];
              nixos = [ ];
              homeManager = [ "exampleRoot" ];
            };
          }
        ];
        inherit (provider.sncsInternal.helpers) assembleHostModules;
        catalog.feature.test =
          builtins.head
            (provider.flake.lib.mkFeature {
              name = "test";
              nativeWrites = [ "exampleRoot" ];
            }).sncs.localRegistrations.features
          // {
            file = "test.nix";
          };
        host = {
          name = "home";
          class = "homeManager";
          features = [ "test" ];
        };
      in
      builtins.length (assembleHostModules catalog host);

    assembledFeatures =
      let
        modules = extended.sncsInternal.helpers.assembleHostModules orderCatalog orderHost;
      in
      map (m: m._file) modules == [
        "b.nix"
        "a.nix"
      ];

    featureOrder =
      let
        selected = extended.sncsInternal.helpers.resolveHostFeatures orderCatalog orderHost;
      in
      map (feature: feature.name) selected == [
        "b"
        "a"
      ];
  };
}
