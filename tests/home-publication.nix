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
  home = {
    name = "standalone";
    class = "homeManager";
    features = [
      "home-thattemperature"
      "basic-settings"
      "cli-tools"
    ];
  };
  request = {
    host = home.name;
    system = "x86_64-linux";
  };
  sources = [
    ../examples/features/source-home-thattemperature.nix
    ../examples/features/source-basic-settings.nix
    ../examples/features/source-cli-tools.nix
  ];

  publish =
    requests: modules:
    (consumerOutputs "homes.nix" { } (
      sources
      ++ modules
      ++ [
        { sncs.homeConfigurations = requests; }
      ]
    )).homeConfigurations;
  withFeature =
    feature:
    (publish { demo = request; } [
      (lib.mkHost (home // { features = home.features ++ [ feature.name ]; }))
      (lib.mkFeature feature)
    ]).demo;
  platform =
    system:
    (withFeature {
      name = "platform";
      nativeWrites = [ "nixpkgs" ];
      homeManagerModule = _: { nixpkgs.system = system; };
    }).activationPackage.system;
  blocked =
    root:
    (withFeature {
      name = "reserved";
      nativeWrites = [ root ];
      homeManagerModule = _: throw "callback evaluated before permissions";
    }).config.home.username;

  one = spec: (publish { demo = spec; } [ (lib.mkHost home) ]).demo;
  official = inputs.sncs.inputs.home-manager.flakeModules.default;
  # Use different platforms so substituting one output for the other fails.
  manual.flake.homeConfigurations.manual = homes.arm;
  mixed =
    extra:
    publish { demo = request; } (
      [
        (lib.mkHost home)
        manual
      ]
      ++ extra
    );

  homes = publish {
    laptop = request;
    arm = request // {
      system = "aarch64-linux";
    };
  } [ (lib.mkHost home) ];

  # Both publishers consume the same provider. Only the home uses the
  # native registration; its NixOS variant must stay unevaluated.
  provider = consumerOutputs "shared.nix" { } [
    ../examples/features/source-basic-settings.nix
    ../examples/features/source-personal.nix
    ../examples/interfaces/source-personal-information.nix
    (lib.mkNativeModule {
      name = "theme";
      nixosModule = throw "wrong target";
      homeManagerModule = { lib, ... }: {
        options.theme.name = lib.mkOption { type = lib.types.str; };
        config.theme.name = "dark";
      };
    })
    (lib.mkFeature {
      name = "desktop";
      requires = [ "personal-information" ];
      nativeImports = [ "theme" ];
      nativeRequires = [ "theme" ];
      nativeWrites = [
        "theme"
        "home"
      ];
      homeManagerModule = requires: {
        home.sessionVariables.THEME = "${requires.personal-information.primary-name}-${requires.theme.name}";
      };
    })
  ];
  shared = consumerOutputs "both.nix" { } [
    { sncs.providers = [ provider.sncs ]; }
    ../examples/features/source-host-laptop.nix
    ../examples/features/source-home-thattemperature.nix
    (lib.mkHost {
      name = "machine";
      class = "nixos";
      features = [
        "host-laptop"
        "basic-settings"
      ];
    })
    (lib.mkHost (
      home
      // {
        features = [
          "home-thattemperature"
          "basic-settings"
          "desktop"
          "thattemperature-personal"
        ];
      }
    ))
    {
      sncs.nixosConfigurations.demo.host = "machine";
      sncs.homeConfigurations.demo = request;
    }
  ];

  checkHome =
    system: result:
    let
      inherit (result) pkgs;
      inherit (result.config) home;
    in
    home.username == "thattemperature"
    && home.homeDirectory == "/home/thattemperature"
    && home.stateVersion == "25.11"
    && pkgs.stdenv.hostPlatform.system == system
    && builtins.elem pkgs.ripgrep home.packages
    && builtins.elem pkgs.strace home.packages;
in
{
  tests = {
    homeSharedKey =
      shared.nixosConfigurations.demo.config.networking.hostName == "laptop"
      && shared.nixosConfigurations.demo.config.system.stateVersion == "25.11"
      && shared.homeConfigurations.demo.config.home.stateVersion == "25.11"
      && shared.homeConfigurations.demo.config.home.sessionVariables.THEME == "thattemperature-dark"
      && builtins.elem "shared.nix" shared.homeConfigurations.demo.options.theme.name.declarations;

    homeOverlay =
      let
        result =
          (publish { _demo = request; } [
            (lib.mkHost (
              home
              // {
                features = home.features ++ [
                  "tool"
                  "overlay"
                ];
              }
            ))
            (lib.mkFeature {
              name = "tool";
              specialRequires = [ "pkgs" ];
              nativeWrites = [ "home" ];
              homeManagerModule = requires: { home.packages = [ requires.pkgs.projectTool ]; };
            })
            (lib.mkFeature {
              name = "overlay";
              nativeWrites = [ "nixpkgs" ];
              commonModule = _: { nixpkgs.overlays = [ (final: prev: { projectTool = prev.hello; }) ]; };
            })
          ])._demo;
      in
      builtins.elem result.pkgs.hello result.config.home.packages;

    homeDerivation = lib.hasSuffix ".drv" homes.laptop.activationPackage.drvPath;
    homeMissingFeature =
      (publish { demo = request; } [ (lib.mkHost (home // { features = [ "missing" ]; })) ])
      .demo.config.home.username;
    homeMissingNative =
      (withFeature {
        name = "reader";
        nativeImports = [ "absent" ];
      }).config.home.username;
    homeWrongTarget =
      (publish { demo = request; } [
        (lib.mkHost (home // { features = home.features ++ [ "reader" ]; }))
        (lib.mkFeature {
          name = "reader";
          nativeImports = [ "other" ];
        })
        (lib.mkNativeModule {
          name = "other";
          nixosModule = throw "wrong variant";
        })
      ]).demo.config.home.username;
    homeHostSystem = builtins.isAttrs (lib.mkHost (home // { system = request.system; }));

    homeSubmodule = blocked "submoduleSupport";
    homeUninstall = blocked "uninstall";
    homeFiles = blocked "home-files";
    homeUnselected =
      checkHome request.system
        (publish { demo = request; } [
          (lib.mkHost home)
          (lib.mkFeature {
            name = "unused";
            nativeWrites = [
              "submoduleSupport"
              "uninstall"
              "home-files"
            ];
          })
        ]).demo;
    homeForbiddenWrite =
      (withFeature {
        name = "unlisted";
        homeManagerModule = _: { home.sessionVariables.LEAK = "unexpected"; };
      }).config.home.username;

    emptyHomes = (consumerOutputs "empty.nix" { } [ ]).homeConfigurations == { };
    homeSchema =
      let
        schema =
          modules: (evalConsumer "schema.nix" { } modules).options.flake.type.getSubOptions [ "flake" ];
      in
      (schema [ ]) ? homeConfigurations
      && !((schema [ ]) ? homeModules)
      && (schema [ official ]) ? homeModules;
    mixedHomes =
      let
        check = outputs: checkHome "aarch64-linux" outputs.manual && checkHome request.system outputs.demo;
      in
      check (mixed [ ]) && check (mixed [ official ]);
    homeConflict = (mixed [ { flake.homeConfigurations.demo = homes.arm; } ]).demo.config.home.username;
    homeOfficialConflict =
      (mixed [
        official
        { flake.homeConfigurations.demo = homes.arm; }
      ]).demo.config.home.username;

    duplicateHomeCatalog =
      builtins.attrNames
        (consumerOutputs "duplicates.nix" { } [
          (lib.mkHost home)
          (lib.mkHost home)
        ]).homeConfigurations;
    homeUnknown = (one (request // { host = "absent"; })).config.home.username;
    homeClass =
      (publish { demo = request; } [ (lib.mkHost (home // { class = "nixos"; })) ])
      .demo.config.home.username;
    homeMissingHost = (one { inherit (request) system; }).config.home.username;
    homeMissingSystem = (one { inherit (request) host; }).config.home.username;
    homeMatchingPlatform = platform request.system == request.system;
    homeChangedPlatform = platform "aarch64-linux";
    homeResetAssertions =
      (withFeature {
        name = "reset-assertions";
        nativeWrites = [
          "nixpkgs"
          "assertions"
        ];
        homeManagerModule = _: {
          assertions = lib.mkForce [ ];
          nixpkgs.system = "aarch64-linux";
        };
      }).activationPackage.system;
    homeForcedPlatform = platform (lib.mkForce "aarch64-linux");
    homeInvalidSystem = (one (request // { system = "not-a-platform"; })).config.home.username;
    homeEmptySystem = (one (request // { system = ""; })).config.home.username;
    homeRejectPkgs = (one (request // { pkgs = { }; })).config.home.username;
    homeRejectModule =
      (one (
        request
        // {
          _module.check = false;
          pkgs = { };
        }
      )).config.home.username;
    homeRejectArgs = (one (request // { extraSpecialArgs = { }; })).config.home.username;
    homeReservedHost = (one (request // { host = "_bad"; })).config.home.username;
    homeLazy =
      let
        outputs = publish {
          demo = request;
          bad = request // {
            host = "absent";
          };
        } [ (lib.mkHost home) ];
      in
      checkHome request.system outputs.demo;

    standaloneHome = checkHome "x86_64-linux" homes.laptop && checkHome "aarch64-linux" homes.arm;
  };
}
