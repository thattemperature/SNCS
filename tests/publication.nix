# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, consumerOutputs, ... }:
let
  inherit (inputs) sncs nixpkgs;
  inherit (sncs) lib;
  withFeature =
    feature:
    publish (
      baseModules
      ++ [
        (register (machine // { features = machine.features ++ [ feature.name ]; }))
        (lib.mkFeature feature)
      ]
    );
  baseModules = [
    ../examples/features/source-host-laptop.nix
    ../examples/features/source-basic-settings.nix
  ];
  laptopModules = [ (register machine) ] ++ baseModules;
  laptop = publish laptopModules;
  requestWith =
    extra: (publish (laptopModules ++ [ { sncs.nixosConfigurations.demo = extra; } ])).class;
  request = {
    sncs.nixosConfigurations.demo.host = "example";
  };
  publish = modules: (consumer ([ request ] ++ modules)).nixosConfigurations.demo;
  consumer = consumerOutputs "SNCS consumer fixture" { inherit nixpkgs; };
  register = host: { inputs, ... }: inputs.sncs.lib.mkHost host;
  machine = {
    name = "example";
    class = "nixos";
    features = [
      "host-laptop"
      "basic-settings"
    ];
  };
in
{
  tests = {
    registrationOnly =
      let
        outputs = consumer [
          ../examples/hosts/source-laptop.nix
          ../examples/hosts/source-home-manager.nix
        ];
        hosts = builtins.sort builtins.lessThan (map (entry: entry.name) outputs.sncs.hosts);
      in
      hosts == [
        "laptop"
        "thattemperature"
      ]
      && outputs.nixosConfigurations == { }
      && outputs.homeConfigurations == { };
    nixosRejectPkgs = requestWith { pkgs = { }; };
    nixosRejectModule = requestWith {
      _module.check = false;
      pkgs = { };
    };
    missingHost = (publish [ ]).class;
    wrongClass = (publish [ (register (machine // { class = "homeManager"; })) ]).class;
    duplicateHosts =
      builtins.attrNames
        (consumer [
          ({
            _file = "alpha";
            imports = [ (register machine) ];
          })
          ({
            _file = "beta";
            imports = [ (register machine) ];
          })
        ]).nixosConfigurations;

    # The class alone must be enough to trigger selection checks, without
    # entering the native configuration or calling feature callbacks.
    missingFeature = (publish [ (register machine) ]).class;
    lazyCallback =
      (withFeature {
        name = "lazy";
        nixosModule = _: throw "callback evaluated during selection";
      }).class == "nixos";
    unselectedBlockedFeature =
      let
        other = lib.mkFeature {
          name = "other";
          nativeWrites = [ "image" ];
        };
      in
      (publish (
        [
          (register machine)
          other
        ]
        ++ baseModules
      )).class == "nixos";

    featureLocation =
      let
        files = laptop.options.networking.hostName.files;
      in
      builtins.any (lib.hasSuffix "/examples/features/source-host-laptop.nix") files;
    laptop =
      laptop.config.networking.hostName == "laptop"
      && laptop.config.system.stateVersion == "25.11"
      && laptop.pkgs.stdenv.hostPlatform.system == "x86_64-linux";

    blocked =
      (withFeature {
        name = "blocked";
        nativeWrites = [ "home-manager" ];
      }).class;

    # The root is permitted by SNCS but not declared by the native evaluator.
    unknownNativeOption =
      (withFeature {
        name = "unknown-root";
        nativeWrites = [ "missingSNCSOption" ];
        nixosModule = _: { missingSNCSOption.value = true; };
      }).config.networking.hostName;

    # Real NixOS supplies both the target library and package set.
    specialArguments =
      (withFeature {
        name = "special";
        nativeWrites = [ "networking" ];
        specialRequires = [
          "lib"
          "pkgs"
        ];
        nixosModule = requires: {
          networking.domain = requires.lib.concatStrings [
            requires.pkgs.stdenv.hostPlatform.system
            ".test"
          ];
        };
      }).config.networking.domain == "x86_64-linux.test";
    duplicateRequest =
      let
        marker = lib.mkFeature {
          name = "marker";
          nativeWrites = [ "networking" ];
          nixosModule = _: { networking.search = [ "here.test" ]; };
        };
        system = publish [
          (register (
            machine
            // {
              features = [
                "host-laptop"
                "marker"
                "marker"
              ];
            }
          ))
          ../examples/features/source-host-laptop.nix
          marker
        ];
      in
      system.config.networking.search == [ "here.test" ];

    derivation =
      let
        system = withFeature {
          name = "container";
          nativeWrites = [
            "boot"
            "fileSystems"
          ];
          nixosModule = _: {
            boot.isContainer = true;
            fileSystems."/" = {
              device = "none";
              fsType = "tmpfs";
            };
          };
        };
      in
      lib.hasSuffix ".drv" system.config.system.build.toplevel.drvPath;
  };
}
