# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, ... }:
let
  inherit (inputs.sncs) lib;
  generation = inputs.flake-parts.lib.evalFlakeModule { inherit inputs; } {
    systems = [ ];
    imports = [
      ../src/options/internal.nix
      ../src/lib/generation
    ];
  };
  inherit (generation.config.sncsInternal.helpers) mkTargetFeatureModule;

  # No NixOS defaults or pkgs argument. Only these roots are available.
  fixture = {
    options = {
      networking.hostName = lib.mkOption {
        type = lib.types.str;
        default = "laptop";
      };
      networking.domain = lib.mkOption { type = lib.types.str; };
      networking.search = lib.mkOption { type = lib.types.listOf lib.types.str; };
      result = lib.mkOption { type = lib.types.raw; };
      _driver = lib.mkOption { type = lib.types.str; };
      services = lib.mkOption { type = lib.types.raw; };
      lib = lib.mkOption { type = lib.types.raw; };
      unused = lib.mkOption {
        type = lib.types.str;
        default = throw "unused option was forced";
      };
    };
  };

  evaluateFeature =
    declaration:
    let
      registration = lib.mkFeature declaration;
      feature = builtins.head registration.sncs.localRegistrations.features;
    in
    lib.evalModules {
      class = "nixos";
      modules = [
        fixture
        (mkTargetFeatureModule feature.declaration "nixos" {
          activeLocalNames = [ ];
          forwarded = [ ];
          user = null;
        })
      ];
    };

  # Use a raw option to observe the callback result without coercion.
  readProjection =
    requirements: read:
    let
      reader = requirements // {
        name = "reader";
        nativeWrites = [
          "result"
          "absentNamespace"
          "unused"
        ];
        nixosModule = requires: { result = read requires; };
      };
    in
    (evaluateFeature reader).config.result;

  unsupported =
    wrapper:
    (evaluateFeature {
      name = "invalid-wrapper";
      commonModule = _: lib.mkIf false (wrapper { });
    }).config.networking.hostName;

  requestingPackages = readProjection { specialRequires = [ "pkgs" ]; };
  withUnusedOption = readProjection { nativeRequires = [ "unused" ]; };
in
{
  tests = {
    # Guards run on common and target fragments, even under false conditions.
    noWrite =
      (evaluateFeature {
        name = "bad";
        nixosModule = _: { networking.domain = "example.net"; };
      }).config.networking.domain;
    common =
      (evaluateFeature {
        name = "common";
        nativeWrites = [ "networking" ];
        commonModule = _: { networking.domain = "example.net"; };
        homeManagerModule = _: throw "wrong class";
      }).config.networking.domain == "example.net";
    wrapped =
      (evaluateFeature {
        name = "wrapped";
        nativeWrites = [ "networking" ];
        commonModule =
          _: lib.mkMerge [ (lib.mkIf true (lib.mkForce { networking.domain = "wrapped.test"; })) ];
        nixosModule = _: { networking.domain = "ordinary.test"; };
      }).config.networking.domain == "wrapped.test";
    disabledWrite =
      (evaluateFeature {
        name = "conditional";
        nativeWrites = [ "networking" ];
        nixosModule = _: lib.mkIf false { networking.hostName = "disabled"; };
      }).config.networking.hostName == "laptop";
    orderedValue =
      (evaluateFeature {
        name = "ordered";
        nativeWrites = [ "networking" ];
        commonModule = _: { networking.search = [ "base" ]; };
        nixosModule = _: { networking.search = lib.mkBefore [ "first" ]; };
      }).config.networking.search == [
        "first"
        "base"
      ];
    hiddenWrite =
      (evaluateFeature {
        name = "hidden";
        commonModule = _: lib.mkIf false { networking.domain = "bad"; };
      }).config.networking.domain;
    unsupportedWrapper = unsupported lib.mkBefore;
    unsupportedAfter = unsupported lib.mkAfter;
    unsupportedDefinition = unsupported (
      value:
      lib.mkDefinition {
        file = "wrapper.nix";
        inherit value;
      }
    );
    invalidFragment =
      (evaluateFeature {
        name = "invalid";
        nixosModule = _: [ ];
      }).config.networking.hostName;

    nativeRead =
      (evaluateFeature {
        name = "read";
        nativeRequires = [
          "networking"
          "absentNamespace"
        ];
        nativeWrites = [
          "networking"
          "absentNamespace"
          "services"
        ];
        nixosModule = requires: {
          networking.domain =
            assert builtins.attrNames requires == [ "networking" ];
            "${requires.networking.hostName}.test";
        };
      }).config.networking.domain == "laptop.test";
    # Native roots obey the target permission rules, not SNCS identifier rules.
    nativeUnderscore =
      (evaluateFeature {
        name = "driver";
        nativeRequires = [ "_driver" ];
        nativeWrites = [
          "_driver"
          "result"
        ];
        commonModule = _: { _driver = "native"; };
        nixosModule = requires: { result = requires._driver; };
      }).config.result == "native";
    ignoredCollision =
      (evaluateFeature {
        name = "conflict";
        specialRequires = [ "lib" ];
        nativeRequires = [ "lib" ];
        nativeWrites = [ "lib" ];
        commonModule = _: { };
      }).config.networking.hostName;

    packageKey = requestingPackages builtins.attrNames == [ "pkgs" ];
    missingPackages = requestingPackages (requires: requires.pkgs.hello.name);
    missingRootFallback =
      readProjection { nativeRequires = [ "absentNamespace" ]; } (
        requires: requires.absentNamespace or "fallback"
      ) == "fallback";
    lazyNativeValue = withUnusedOption (requires: requires ? unused);
    demandedNativeValue = withUnusedOption (requires: requires.unused);
  };
}
