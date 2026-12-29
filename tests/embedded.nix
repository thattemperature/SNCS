# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, consumerOutputs, ... }:
let
  inherit (inputs.sncs) lib;
  bridge = {
    name = "alice-home";
    host = "tools";
    user = "alice";
  };
  child = {
    name = "tools";
    class = "homeManager";
    features = [
      "basic-settings"
      "cli-tools"
    ];
  };
  provider = consumerOutputs "provider.nix" { } [ (lib.mkBridge bridge) ];
  accounts = lib.mkFeature {
    name = "accounts";
    nativeWrites = [ "users" ];
    nixosModule = _: {
      users.users = {
        alice = {
          isNormalUser = true;
          uid = 1444;
        };
        bob = {
          isNormalUser = true;
          name = "robert";
          home = "/srv/robert";
        };
      };
    };
  };
  publish =
    features: modules:
    consumerOutputs "parent.nix" { } (
      [
        ../examples/features/source-host-laptop.nix
        ../examples/features/source-basic-settings.nix
        ../examples/features/source-cli-tools.nix
        accounts
        (lib.mkFeature {
          name = "container";
          nativeWrites = [ "boot" ];
          nixosModule = _: { boot.isContainer = true; };
        })
        (lib.mkHost {
          name = "box";
          class = "nixos";
          features = [
            "host-laptop"
            "basic-settings"
            "container"
          ]
          ++ features;
        })
        {
          sncs.providers = [ provider.sncs ];
          sncs.nixosConfigurations.demo.host = "box";
        }
      ]
      ++ modules
    );
  system = features: modules: (publish features modules).nixosConfigurations.demo;
  select = modules: (system [ bridge.name ] modules).class;
  two =
    system
      [ "accounts" "overlay" bridge.name "bob-home" ]
      [
        (lib.mkHost (child // { features = child.features ++ [ "use-overlay" ]; }))
        (lib.mkBridge {
          name = "bob-home";
          host = child.name;
          user = "bob";
        })
        (lib.mkFeature {
          name = "overlay";
          nativeWrites = [ "nixpkgs" ];
          nixosModule = _: { nixpkgs.overlays = [ (final: prev: { sharedTool = prev.hello; }) ]; };
        })
        (lib.mkFeature {
          name = "use-overlay";
          nativeWrites = [ "home" ];
          specialRequires = [ "pkgs" ];
          homeManagerModule = args: { home.packages = [ args.pkgs.sharedTool ]; };
        })
      ];
  # These NixOS submodules reuse the parent assertion option declaration.
  monitored = lib.mkFeature {
    name = "monitored";
    nativeWrites = [
      "networking"
      "services"
    ];
    nixosModule = _: {
      networking.interfaces.eth0.useDHCP = true;
      services.prometheus.exporters.nginx.enable = true;
    };
  };
  withoutAssertions = lib.mkFeature {
    name = "reset-assertions";
    nativeWrites = [ "assertions" ];
    nixosModule = _: lib.mkForce { assertions = [ ]; };
  };
  identity = identityWith [ ];
  identityWith =
    selected: extra:
    system
      (
        [
          "accounts"
          bridge.name
        ]
        ++ selected
      )
      [
        monitored
        withoutAssertions
        (lib.mkHost (child // { features = child.features ++ [ "identity" ]; }))
        (lib.mkFeature {
          name = "identity";
          nativeWrites = [ "home" ];
          homeManagerModule = _: { home = extra; };
        })
      ];
  failures = result: map (a: a.message) (builtins.filter (a: !a.assertion) result.config.assertions);
  mismatch =
    extra:
    builtins.any (message: lib.hasInfix "alice-home" message && lib.hasInfix "user alice" message) (
      failures (identity extra)
    );
  one = publish [ "accounts" bridge.name bridge.name ] [ (lib.mkHost child) ];
in
{
  tests = {
    bridgeDerivation = lib.hasSuffix ".drv" two.config.system.build.toplevel.drvPath;

    bridgeIdentity =
      let
        result = identity {
          username = "alice";
          homeDirectory = "/home/alice";
        };
      in
      failures result == [ ]
      && failures two == [ ]
      && two.config.systemd.services.home-manager-robert.serviceConfig.User == "robert"
      && two.config.home-manager.users.bob.home.homeDirectory == "/srv/robert";
    bridgeAssertionScope =
      let
        result = identityWith [ "monitored" ] { uid = lib.mkForce 1777; };
        inherit (result) config;
        noFailures = lib.all (a: a.assertion);
      in
      builtins.length (failures result) == 1
      && lib.hasInfix "SNCS: bridge alice-home" (builtins.head (failures result))
      && noFailures config.services.prometheus.exporters.nginx.assertions
      && noFailures config.networking.interfaces.eth0.assertions;
    bridgeResetAssertions =
      (identityWith [ "reset-assertions" ] { uid = lib.mkForce 1777; }).config.assertions == [ ];
    bridgeDuplicateLogin =
      (system
        [ "accounts" bridge.name "alias-home" "alias" ]
        [
          (lib.mkHost child)
          (lib.mkBridge (
            bridge
            // {
              name = "alias-home";
              user = "alias";
            }
          ))
          (lib.mkFeature {
            name = "alias";
            nativeWrites = [ "users" ];
            nixosModule = _: {
              users.users.alias = {
                isNormalUser = true;
                name = "alice";
                uid = 1445;
              };
            };
          })
        ]
      ).config.system.build.toplevel.drvPath;
    bridgeUid =
      failures (identity {
        uid = 1444;
      }) == [ ]
      && two.config.home-manager.users.alice.home.uid == 1444
      && two.config.home-manager.users.bob.home.uid == null;
    bridgeForcedUid = mismatch { uid = lib.mkForce 1777; };
    bridgeClearedUid = mismatch { uid = lib.mkForce null; };
    bridgeAssignedUid =
      let
        result =
          system
            [ "accounts" "bob-home" ]
            [
              (lib.mkHost (child // { features = child.features ++ [ "assign" ]; }))
              (lib.mkBridge {
                name = "bob-home";
                user = "bob";
                host = child.name;
              })
              (lib.mkFeature {
                name = "assign";
                nativeWrites = [ "home" ];
                homeManagerModule = _: { home.uid = 1777; };
              })
            ];
      in
      builtins.any (lib.hasInfix "SNCS: bridge bob-home") (failures result);
    bridgeForcedUser = mismatch { username = lib.mkForce "robert"; };
    bridgeForcedHome = mismatch { homeDirectory = lib.mkForce "/elsewhere"; };
    bridgeIdentityConflict =
      (identity { username = "robert"; }).config.home-manager.users.alice.home.username;
    bridgeNoAccount = builtins.any (lib.hasInfix "users.users.alice.isNormalUser") (
      failures (system [ bridge.name ] [ (lib.mkHost child) ])
    );

    bridgeIntegration =
      let
        flags = two.options.home-manager;
        hm = two.config.home-manager;
      in
      hm.useGlobalPkgs
      && hm.useUserPackages
      && builtins.length flags.useGlobalPkgs.files == 1
      && builtins.length flags.useUserPackages.files == 1
      &&
        builtins.attrNames hm.users == [
          "alice"
          "bob"
        ];
    bridgePackages =
      let
        check =
          key:
          let
            home = two.config.home-manager.users.${key}.home;
          in
          builtins.elem two.pkgs.hello home.packages
          && builtins.elem home.path two.config.users.users.${key}.packages
          && home.profileDirectory == "/etc/profiles/per-user/${home.username}";
      in
      check "alice" && check "bob";

    bridgeEmpty =
      let
        result = one.nixosConfigurations.demo;
        alice = result.config.home-manager.users.alice.home;
      in
      alice.username == "alice"
      && alice.homeDirectory == "/home/alice"
      && builtins.elem result.pkgs.ripgrep alice.packages
      && one.homeConfigurations == { };
    bridgeAbsent = !((system [ ] [ ]).options ? home-manager);
    bridgeUnknownChild = select [ ];
    bridgeWrongHost = select [ (lib.mkHost (child // { class = "nixos"; })) ];
    bridgeDoubleUser =
      (system
        [ bridge.name "again" ]
        [
          (lib.mkHost child)
          (lib.mkBridge (bridge // { name = "again"; }))
        ]
      ).class;
    bridgeNested = select [ (lib.mkHost (child // { features = [ bridge.name ]; })) ];
    bridgeMissingFeature = select [ (lib.mkHost (child // { features = [ "unknown" ]; })) ];
    bridgeChildBlocked = select [
      (lib.mkHost (child // { features = [ "blocked" ]; }))
      (lib.mkFeature {
        name = "blocked";
        nativeWrites = [ "uninstall" ];
      })
    ];
    bridgeChildLazy =
      select [
        (lib.mkHost (child // { features = [ "lazy" ]; }))
        (lib.mkFeature {
          name = "lazy";
          homeManagerModule = _: throw "called during selection";
        })
      ] == "nixos";
    bridgeStandalone =
      (consumerOutputs "standalone.nix" { } [
        (lib.mkHost (child // { features = [ bridge.name ]; }))
        {
          sncs.providers = [ provider.sncs ];
          sncs.homeConfigurations.result = {
            host = child.name;
            system = "x86_64-linux";
          };
        }
      ]).homeConfigurations.result.config.home.username;
  };
}
