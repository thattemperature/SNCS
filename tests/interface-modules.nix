# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, evalConsumer, ... }:

let
  inherit (inputs.sncs) lib;
  framework = inputs.flake-parts.lib.evalFlakeModule { inherit inputs; } {
    systems = [ ];
    imports = [ ../src ];
  };
  inherit (framework.config.sncsInternal.helpers) assembleHostModules;

  # Exercise the same assembly as publication against a small native option tree.
  evaluate =
    declarations: features: extra:
    let
      consumer = evalConsumer "exchange.nix" { } (
        map lib.mkInterface declarations ++ map lib.mkFeature features
      );
      host = {
        class = "nixos";
        name = "fixture";
        features = map (feature: feature.name) features;
      };
    in
    lib.evalModules {
      class = host.class;
      modules = [
        { options.result = lib.mkOption { type = lib.types.raw; }; }
        extra
      ]
      ++ assembleHostModules consumer.config.sncs.catalog host;
    };

  text = {
    name = "text";
    inputs.line.type = lib.types.str;
    outputs.message = {
      type = lib.types.str;
      value = data: data.line;
    };
  };
  writer = name: extendModule: {
    inherit name extendModule;
    extends = [ "text" ];
  };
  reader = {
    name = "reader";
    requires = [ "text" ];
    nativeWrites = [ "result" ];
    commonModule = requires: { result = requires.text.message; };
  };
  read = writers: (evaluate [ text ] ([ reader ] ++ writers) { }).config.result;

  collection = {
    name = "collection";
    inputs.names.type = lib.types.listOf lib.types.str;
    inputs.labels.type = lib.types.attrsOf lib.types.str;
    inputs.unused.type = lib.types.str;
    outputs.summary = {
      type = lib.types.raw;
      value = data: { inherit (data) names labels; };
    };
    outputs.unused = {
      type = lib.types.str;
      value = _: throw "unrelated output forced";
    };
  };
  # A feature and interface can share a name. Repeated requests activate it once.
  collector = {
    name = "collection";
    requires = [
      "collection"
      "collection"
    ];
    nativeWrites = [ "result" ];
    commonModule = requires: { result = requires.collection.summary; };
  };
  summary = writers: (evaluate [ collection ] ([ collector ] ++ writers) { }).config.result;
in
{
  tests = {
    missingInput = read [ ];
    mixedContributions =
      read [
        {
          name = "mixed";
          extends = [
            "unknown"
            "text"
          ];
          specialRequires = [ "lib" ];
          extendModule =
            requires:
            requires.lib.mkIf true {
              text.line = "present";
              unknown = throw "discarded destination was forced";
            };
        }
      ] == "present";
    unknownInput = read [
      (writer "wrong" (_: {
        text.typo = "bad";
      }))
    ];
    privateWrite = read [
      {
        name = "intruder";
        commonModule = _: { sncs.inputs.text.line = "bad"; };
      }
    ];
    emptyInputs =
      summary [ ] == {
        names = [ ];
        labels = { };
      };
    mergedInputs =
      summary [
        {
          name = "first";
          extends = [ "collection" ];
          extendModule = _: { collection.names = lib.mkBefore [ "one" ]; };
        }
        {
          name = "second";
          extends = [ "collection" ];
          extendModule = _: {
            collection.names = [ "two" ];
            collection.labels.work = "laptop";
          };
        }
      ] == {
        names = [
          "one"
          "two"
        ];
        labels.work = "laptop";
      };
    # Only the interface field name is subject to the naming policy.
    underscorePayload =
      (summary [
        {
          name = "writer";
          extends = [ "collection" ];
          extendModule = _: { collection.labels._id = "_private"; };
        }
      ]).labels._id == "_private";
    wrongInput = read [
      (writer "writer" (_: {
        text.line = 42;
      }))
    ];
    wrongOutput =
      let
        invalid = text // {
          outputs.message = {
            type = lib.types.str;
            value = _: 42;
          };
        };
      in
      (evaluate [ invalid ] [ reader ] { }).config.result;
    readOnlyOutput =
      (evaluate [ text ] [ reader ] {
        sncs.outputs.text.message = lib.mkForce "replacement";
      }).config.result;

    inactiveContributions =
      let
        feature = {
          name = "alone";
          extends = [
            "text"
            "unknown"
          ];
          extendModule = _: {
            text = throw "inactive value forced";
            unknown = throw "unknown value forced";
          };
          nativeWrites = [ "result" ];
          nixosModule = _: { result = true; };
        };
        system = evaluate [ text ] [ feature ] { };
      in
      system.config.result && !(system.options ? sncs);

    # Only outputs enter requires. An absent native root adds no key.
    interfaceProjection =
      let
        feature = reader // {
          nativeRequires = [ "text" ];
          nativeWrites = [
            "text"
            "result"
          ];
          commonModule = requires: {
            result =
              builtins.attrNames requires == [ "text" ] && builtins.attrNames requires.text == [ "message" ];
          };
        };
      in
      (evaluate
        [ text collection ]
        [
          feature
          {
            name = "another";
            requires = [ "collection" ];
          }
        ]
        { }
      ).config.result;

    # The declarations form a cycle, but the demanded values do not.
    interfaceCycle =
      let
        left = {
          name = "left";
          requires = [ "text" ];
          extends = [ "other" ];
          extendModule = _: { other.line = "start"; };
          nativeWrites = [ "result" ];
          nixosModule = requires: { result = requires.text.message; };
        };
        right = {
          name = "right";
          requires = [ "other" ];
          extends = [ "text" ];
          extendModule = requires: { text.line = requires.other.message + "!"; };
        };
      in
      (evaluate
        [
          text
          (text // { name = "other"; })
        ]
        [ left right ]
        { }
      ).config.result == "start!";

    wrappedContribution =
      read [
        (writer "base" (_: {
          text.line = "base";
        }))
        (writer "override" (
          _:
          lib.mkMerge [
            (lib.mkIf false { text.line = throw "disabled payload forced"; })
            (lib.mkIf true (lib.mkForce { text.line = "winner"; }))
          ]
        ))
      ] == "winner";

    hiddenContribution = read [
      (writer "hidden" (_: lib.mkIf false (lib.mkMerge [ { unauthorized = { }; } ])))
    ];
    orderedContribution = read [ (writer "order" (_: lib.mkAfter { })) ];
    invalidContribution = read [ (writer "invalid" (_: [ ])) ];
  };
}
