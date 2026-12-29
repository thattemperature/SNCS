# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, consumerOutputs, ... }:
let
  inherit (inputs.sncs) lib;
  link = {
    name = "link";
    host = "tools";
    user = "alice";
    forward = [
      "message"
      "message"
    ];
  };
  data = lib.mkInterface {
    name = "message";
    inputs.text.type = lib.types.str;
    outputs.greeting = {
      type = lib.types.str;
      value = d: d.text;
    };
    outputs.unused = {
      type = lib.types.str;
      value = _: throw "unread output";
    };
  };
  writer =
    text:
    lib.mkFeature {
      name = text;
      extends = [ "message" ];
      extendModule = _: { message.text = text; };
    };
  reader = lib.mkFeature {
    name = "reader";
    requires = [ "message" ];
    nativeWrites = [ "home" ];
    homeManagerModule = r: { home.sessionVariables.GREETING = r.message.greeting; };
  };
  publish =
    parentFeatures: childFeatures: extra:
    (consumerOutputs "forward.nix" { } (
      [
        ../examples/features/source-host-laptop.nix
        ../examples/features/source-basic-settings.nix
        (lib.mkHost {
          name = "box";
          class = "nixos";
          features = [
            "host-laptop"
            "basic-settings"
            "users"
          ]
          ++ parentFeatures;
        })
        (lib.mkFeature {
          name = "users";
          nativeWrites = [ "users" ];
          nixosModule = _: {
            users.users.alice.isNormalUser = true;
            users.users.bob.isNormalUser = true;
          };
        })
        (lib.mkHost {
          name = "tools";
          class = "homeManager";
          features = [ "basic-settings" ] ++ childFeatures;
        })
        (lib.mkBridge link)
        (writer "parent")
        (writer "local")
        reader
        { sncs.nixosConfigurations.demo.host = "box"; }
      ]
      ++ extra
    )).nixosConfigurations.demo;
  unknown =
    features:
    (publish features
      [ ]
      [
        (lib.mkFeature {
          name = "ordinary";
          requires = [ "message" ];
        })
      ]
    ).class;
  demo = features: extra: publish [ "link" "parent" ] features ([ data ] ++ extra);
  nested = lib.mkInterface {
    name = "message";
    outputs.greeting = {
      type = lib.types.submodule {
        options.text = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          default = "once";
          apply = x: x + "!";
        };
      };
      value = _: { };
    };
  };
  demand = lib.mkFeature {
    name = "demand";
    requires = [ "message" ];
  };
  write =
    features: fragment:
    (alice (
      demo ([ "writer" ] ++ features) [
        (lib.mkFeature {
          name = "writer";
          extends = [
            "message"
            "idle"
          ];
          extendModule = _: fragment;
        })
      ]
    )).home.username;
  forbidden.message = throw "evaluated forwarded payload";
  alice = result: result.config.home-manager.users.alice;
in
{
  tests = {
    forwardedMixed =
      let
        result =
          demo
            [ "both" "child-data" ]
            [
              (lib.mkInterface {
                name = "note";
                inputs.word.type = lib.types.str;
                outputs.message = {
                  type = lib.types.str;
                  value = d: d.word;
                };
              })
              (lib.mkFeature {
                name = "child-data";
                extends = [ "note" ];
                extendModule = _: { note.word = "local"; };
              })
              (lib.mkFeature {
                name = "both";
                requires = [
                  "note"
                  "message"
                ];
                nativeWrites = [ "home" ];
                homeManagerModule = r: { home.sessionVariables.BOTH = "${r.note.message}-${r.message.greeting}"; };
              })
            ];
      in
      (alice result).home.sessionVariables.BOTH == "local-parent" && !(result.config ? sncs.outputs.note);

    # Publish the same home both ways. If the consumer loses the provider's
    # forward list, the embedded reader also gets the local default.
    importedBridge =
      let
        provider = consumerOutputs "provider.nix" { } [
          (lib.mkBridge (link // { user = "thattemperature"; }))
        ];
        outputs = consumerOutputs "consumer.nix" { } [
          ../examples/features/source-host-laptop.nix
          ../examples/features/source-basic-settings.nix
          ../examples/features/source-home-thattemperature.nix
          reader
          (lib.mkInterface {
            name = "message";
            inputs.words.type = lib.types.listOf lib.types.str;
            outputs.greeting = {
              type = lib.types.str;
              value = d: if d.words == [ ] then "local" else builtins.head d.words;
            };
          })
          (lib.mkFeature {
            name = "parent";
            nativeWrites = [ "users" ];
            nixosModule = _: { users.users.thattemperature.isNormalUser = true; };
            extends = [ "message" ];
            extendModule = _: { message.words = [ "parent" ]; };
          })
          (lib.mkHost {
            name = "box";
            class = "nixos";
            features = [
              "host-laptop"
              "basic-settings"
              "parent"
              "link"
            ];
          })
          (lib.mkHost {
            name = "tools";
            class = "homeManager";
            features = [
              "basic-settings"
              "home-thattemperature"
              "reader"
            ];
          })
          {
            sncs.providers = [ provider.sncs ];
            sncs.nixosConfigurations.demo.host = "box";
            sncs.homeConfigurations.demo = {
              host = "tools";
              system = "x86_64-linux";
            };
          }
        ];
        embedded = outputs.nixosConfigurations.demo.config.home-manager.users.thattemperature;
        standalone = outputs.homeConfigurations.demo.config;
      in
      embedded.home.sessionVariables.GREETING == "parent"
      && standalone.home.sessionVariables.GREETING == "local";

    # An unselected bridge must not affect standalone interface selection.
    forwardedStandalone =
      let
        source = consumerOutputs "external.nix" { } [
          (lib.mkBridge link)
          reader
          data
          ../examples/features/source-basic-settings.nix
          ../examples/features/source-home-thattemperature.nix
          (lib.mkHost {
            name = "tools";
            class = "homeManager";
            features = [
              "basic-settings"
              "home-thattemperature"
              "reader"
              "local"
            ];
          })
          (writer "local")
        ];
        standalone = consumerOutputs "standalone.nix" { } [
          {
            sncs.providers = [ source.sncs ];
            sncs.homeConfigurations.demo = {
              host = "tools";
              system = "x86_64-linux";
            };
          }
        ];
      in
      standalone.homeConfigurations.demo.config.home.sessionVariables.GREETING == "local";
    forwardedFinal =
      let
        result = publish [ "link" ] [ "demand" ] [ nested demand ];
      in
      result.config.sncs.outputs.message.greeting.text == "once!"
      && (alice result).sncs.outputs.message.greeting.text == "once!";
    forwardedOverride =
      let
        result =
          demo
            [ "demand" "override" ]
            [
              demand
              (lib.mkNativeModule {
                name = "override";
                homeManagerModule.sncs.outputs.message.greeting = lib.mkForce "other";
              })
              (lib.mkFeature {
                name = "override";
                nativeImports = [ "override" ];
              })
            ];
      in
      (alice result).sncs.outputs.message.greeting;
    forwardedUnused =
      let
        result = demo [ "demand" ] [ demand ];
      in
      builtins.attrNames (alice result).sncs.outputs.message == [
        "greeting"
        "unused"
      ];
    forwardedNoFallback =
      (alice (publish [ "link" ] [ "reader" ] [ data ])).home.sessionVariables.GREETING;

    forwardedWrite = write [ "reader" ] forbidden;
    forwardedUnreadWrite = write [ ] forbidden;
    forwardedWrappedWrite = write [ ] (lib.mkIf false (lib.mkMerge [ (lib.mkForce forbidden) ]));
    discardedLocal = write [ ] { idle = throw "inactive"; } == "alice";

    # Keep the two missing names in reverse alphabetical order.
    bridgeFirstMissing =
      (publish [ "ordered" ]
        [ ]
        [
          (lib.mkBridge (
            link
            // {
              name = "ordered";
              forward = [
                "zulu"
                "alpha"
              ];
            }
          ))
        ]
      ).class;
    bridgeFirst = unknown [
      "link"
      "ordinary"
    ];
    featureFirst = unknown [
      "ordinary"
      "link"
    ];
    bridgeInactive =
      let
        result = demo [ ] [ ];
      in
      result.config.sncs.outputs.message.greeting == "parent"
      && !((alice result) ? sncs.outputs.message)
      && !((alice result) ? sncs.inputs.message);
    bridgeRead =
      let
        home = alice (demo [ "reader" ] [ ]);
      in
      home.home.sessionVariables.GREETING == "parent" && !(home ? sncs.inputs.message);
    bridgeIndependent =
      let
        system =
          publish [ "parent" "link" "second" ]
            [ "reader" ]
            [
              data
              (lib.mkBridge {
                name = "second";
                host = "local-tools";
                user = "bob";
              })
              (lib.mkHost {
                name = "local-tools";
                class = "homeManager";
                features = [
                  "basic-settings"
                  "reader"
                  "local"
                ];
              })
            ];
        inherit (system.config.home-manager) users;
      in
      users.alice.home.sessionVariables.GREETING == "parent"
      && users.bob.home.sessionVariables.GREETING == "local";
  };
}
