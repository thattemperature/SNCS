# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{
  inputs,
  evalConsumer,
  consumerOutputs,
  ...
}:
let
  inherit (inputs.sncs) lib;
  native =
    declaration: builtins.head (lib.mkNativeModule declaration).sncs.localRegistrations.nativeModules;
  invalidSource = export {
    name = "invalid";
    nixosModule = 42;
  };
  driver = {
    name = "driver";
    nixosModule = _: throw "called during registration";
    homeManagerModule = throw "forced the unused Home Manager variant";
  };
  export = declaration: (consumerOutputs "export.nix" { } [ (lib.mkNativeModule declaration) ]).sncs;
  local =
    records:
    (consumerOutputs "local.nix" { } [ { sncs.localRegistrations.nativeModules = records; } ])
    .sncs.nativeModules;
  imported =
    records:
    (evalConsumer "consumer.nix" { } [ { sncs.providers = [ { nativeModules = records; } ]; } ])
    .config.sncs;
  provided = declaration: {
    inherit (declaration) name;
    inherit declaration;
    file = "source.nix";
  };
  request = name: nativeImports: { inherit name nativeImports; };
  checkImports = names: builtins.isAttrs (lib.mkFeature (request "client" names));
  framework = inputs.flake-parts.lib.evalFlakeModule { inherit inputs; } {
    systems = [ ];
    imports = [ ../src ];
  };
  inherit (framework.config.sncsInternal.helpers) assembleHostModules;

  assemble =
    class: features: modules:
    let
      consumer = evalConsumer "assembly.nix" { } modules;
    in
    assembleHostModules consumer.config.sncs.catalog {
      name = "box";
      inherit class features;
    };

  # Give every entry a distinct source to observe order before Nix merges options.
  located = file: fragment: {
    _file = file;
    imports = [ fragment ];
  };
  dependency =
    name:
    located name (
      lib.mkNativeModule {
        inherit name;
        nixosModule = {
          config.unused = throw "forced module contents during assembly";
        };
      }
    );
  selected =
    class: decl:
    builtins.length (
      assemble class
        [ "client" ]
        [
          (lib.mkNativeModule decl)
          (lib.mkFeature (request "client" [ decl.name ]))
        ]
    );
in
{
  tests = {
    nativeProviderNoTargets =
      builtins.attrNames
        (imported [ (provided { name = "empty"; }) ]).catalog.host;
    nativeProviderUnknown =
      builtins.attrNames
        (imported [ (provided (driver // { typo = true; })) ]).catalog.host;
    # Bypass mkNativeModule: a constructor error would mask missing consumer checks.
    nativeRawProviderInvalid =
      let
        record = provided {
          name = "raw-invalid";
          nixosModule = 42;
        };
      in
      builtins.length (
        assemble "nixos"
          [ "client" ]
          [
            { sncs.providers = [ { nativeModules = [ record ]; } ]; }
            (lib.mkFeature (request "client" [ record.name ]))
          ]
      );
    nativeProviderInvalid = builtins.length (
      assemble "nixos"
        [ "client" ]
        [
          { sncs.providers = [ invalidSource ]; }
          (lib.mkFeature (request "client" [ "invalid" ]))
        ]
    );
    nativeInvalidUnused =
      (imported invalidSource.nativeModules).catalog.nativeModule.invalid.file == "export.nix";

    nativeHomeSelection =
      selected "homeManager" {
        name = "home";
        nixosModule = throw "wrong target";
        homeManagerModule = { };
      } == 2;
    nativeDistinctNames =
      let
        shared = _: throw "invoked during deduplication";
        register =
          name:
          lib.mkNativeModule {
            inherit name;
            nixosModule = shared;
          };
        modules =
          assemble "nixos"
            [ "client" ]
            [
              (register "one")
              (register "two")
              (lib.mkFeature (
                request "client" [
                  "one"
                  "two"
                ]
              ))
            ];
      in
      builtins.length modules == 3;
    nativeOrder =
      let
        # Request order differs from both registration order and lexical order.
        first =
          (request "A" [
            "Z"
            "X"
            "Z"
          ])
          // {
            requires = [
              "J"
              "I"
              "J"
            ];
          };
        second =
          (request "B" [
            "X"
            "Y"
          ])
          // {
            requires = [
              "I"
              "K"
            ];
          };
        modules =
          assemble "nixos"
            [ "A" "B" "A" ]
            [
              (dependency "Y")
              (dependency "X")
              (dependency "Z")
              (located "I" (lib.mkInterface { name = "I"; }))
              (located "K" (lib.mkInterface { name = "K"; }))
              (located "J" (lib.mkInterface { name = "J"; }))
              (located "B" (lib.mkFeature second))
              (located "A" (lib.mkFeature first))
              (lib.mkFeature (request "unused" [ "absent" ]))
            ];
      in
      map (entry: entry._file) modules == [
        "Z"
        "X"
        "Y"
        "J"
        "I"
        "K"
        "A"
        "B"
      ];

    nativeMissing = builtins.length (
      assemble "nixos"
        [ "first" "second" ]
        [
          (lib.mkFeature (request "second" [ "missing" ]))
          (lib.mkFeature (request "first" [ "missing" ]))
        ]
    );
    nativeOtherClass = selected "nixos" {
      name = "other";
      homeManagerModule = throw "wrong class forced";
    };
    nativeUnsupportedHome = selected "homeManager" {
      name = "system-only";
      nixosModule = throw "wrong class forced";
    };
    nativeLazySelection = selected "nixos" driver == 2;
    nativeThrowingSelection = selected "homeManager" driver;
    nativeInvalidSelection = selected "nixos" {
      name = "not-a-module";
      nixosModule = 42;
    };
    nativeRequests =
      let
        names = [
          "X"
          "Y"
        ];
        fragment = lib.mkFeature (request "client" names);
      in
      (builtins.head fragment.sncs.localRegistrations.features).declaration.nativeImports == names;

    nativeRequestEmpty = checkImports [ "" ];
    nativeRequestReserved = checkImports [ "_bad" ];
    nativeRequestFunction = checkImports [ (_: { }) ];
    nativeRequestModule = checkImports [ { imports = [ ]; } ];
    nativeRequestPath = checkImports [ ../flake.nix ];

    nativeDisjointDuplicate =
      let
        os = export {
          name = "driver";
          nixosModule = throw "forced NixOS value";
        };
        home = {
          name = "driver";
          homeManagerModule = throw "forced Home Manager value";
        };
        index =
          (evalConsumer "local.nix" { } [
            (lib.mkNativeModule home)
            { sncs.providers = [ os ]; }
          ]).config.sncs.catalog.nativeModule;
      in
      builtins.attrNames index;
    nativeDuplicate =
      let
        source = export driver;
        outputs = consumerOutputs "duplicate.nix" { } [
          (lib.mkNativeModule {
            name = "driver";
            homeManagerModule = throw "duplicate forced";
          })
          { sncs.providers = [ source ]; }
        ];
      in
      builtins.attrNames outputs.nixosConfigurations;
    nativeDuplicateNixos =
      let
        record = provided {
          name = "driver";
          nixosModule = throw "duplicate forced";
        };
      in
      builtins.attrNames
        (imported [
          record
          (record // { file = "other.nix"; })
        ]).catalog.host;
    nativeBothTargets =
      let
        index = (imported [ (provided driver) ]).catalog.nativeModule;
      in
      builtins.attrNames index == [ "driver" ]
      && index.driver.file == "source.nix"
      && index.driver.declaration ? nixosModule
      && index.driver.declaration ? homeManagerModule;

    nativeExport =
      let
        record = builtins.head (export driver).nativeModules;
      in
      record.file == "export.nix"
      && builtins.isFunction record.declaration.nixosModule
      && record.declaration ? homeManagerModule;
    nativeRoundTrip =
      let
        only = {
          name = "only";
          nixosModule = throw "forced unused target";
        };
        source = export only;
        consumer = evalConsumer "consumer.nix" { } [ { sncs.providers = [ source ]; } ];
        record = builtins.head consumer.config.sncs.registrations.nativeModules;
      in
      record.name == "only"
      && record.file == "export.nix"
      && record.declaration ? nixosModule
      && !(record.declaration ? homeManagerModule)
      && consumer.config.flake.sncs.nativeModules == [ ];
    nativeEmptyLocal =
      (builtins.head (local [
        {
          name = "empty";
          declaration.name = "empty";
        }
      ])).name;
    nativeProviderMismatch =
      (builtins.head
        (imported [ ((provided driver) // { name = "other"; }) ]).registrations.nativeModules
      ).name;
    nativeMissingName = (native { nixosModule = { }; }).name;

    nativeConstructor =
      let
        record = native driver;
      in
      record.name == "driver"
      && builtins.isFunction record.declaration.nixosModule
      && record.declaration ? homeManagerModule;
    nativeMissingTarget = (native { name = "missing"; }).name;
    nativeInvalidName = (native (driver // { name = "_invalid"; })).name;
    nativeUnknownField = (native (driver // { typo = true; })).name;
  };
}
