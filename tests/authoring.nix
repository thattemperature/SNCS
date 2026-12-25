{ inputs, ... }:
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

  machine = {
    name = "example";
    class = "nixos";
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
      && consumer.config.sncs.registrations.features == [ ];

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
    privateHelpers =
      let
        helpers = extended.sncsInternal.helpers;
      in
      builtins.isFunction helpers.buildCatalog
      && builtins.isFunction helpers.resolveHostFeatures
      && builtins.isFunction helpers.mkTargetFeatureModule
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

    directLibrary =
      !(sncs ? mkLib) && builtins.isFunction lib.mkHost && builtins.isFunction lib.mkFeature;

    # Exercise both functions and data through the public library.
    library =
      lib.types.str.check "sncs"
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

    # Assembly must validate selected features before NixOS gets a chance
    # to evaluate them, without running the actual callbacks.
    assembledFeatures =
      let
        inherit (extended.sncsInternal.helpers) assembleHostModules;
        declaration = name: {
          inherit name;
          nativeWrites = [ ];
          nativeRequires = [ ];
          nixosModule = _: throw "assembly invoked a callback";
        };
        catalog.feature = {
          a = {
            file = "a.nix";
            declaration = declaration "a";
          };
          b = {
            file = "b.nix";
            declaration = declaration "b";
          };
        };
        host = {
          name = "order";
          class = "nixos";
          features = [
            "b"
            "a"
            "b"
          ];
        };
        modules = assembleHostModules catalog host;
      in
      map (m: m._file) modules == [
        "b.nix"
        "a.nix"
      ];

    # Test selection order independently of native definition merging.
    featureOrder =
      let
        inherit (extended.sncsInternal.helpers) resolveHostFeatures;
        catalog.feature = {
          a.name = "a";
          b.name = "b";
        };
        host = {
          name = "order";
          features = [
            "b"
            "a"
            "b"
          ];
        };
        selected = resolveHostFeatures catalog host;
      in
      map (feature: feature.name) selected == [
        "b"
        "a"
      ];

  };
}
