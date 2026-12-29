# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, evalConsumer, ... }:

let
  inherit (inputs.sncs) lib;
  host = {
    name = "work_box";
    class = "nixos";
  };
  feature = {
    name = "work_feature";
  };
  interface.name = "work_data";
  contextualKey = name: builtins.baseNameOf "${inputs.sncs}/${name}";
  contextual = contextualKey "examples/features/source-host-laptop.nix";
  inputNamed =
    key:
    builtins.isAttrs (
      lib.mkInterface {
        inherit (interface) name;
        inputs.${key}.type = lib.types.str;
      }
    );
  outputNamed =
    key:
    builtins.isAttrs (
      lib.mkInterface {
        inherit (interface) name;
        outputs.${key} = {
          type = lib.types.str;
          value = _: "valid";
        };
      }
    );

  # Read the request itself: an unknown-host lookup is not name validation.
  request =
    name:
    (evalConsumer "request.nix" { } [
      { sncs.nixosConfigurations._demo.host = name; }
    ]).config.sncs.nixosConfigurations._demo.host;

  # Keep the declaration valid to distinguish a bad record name from a mismatch.
  invalidRecord = {
    name = "_record";
    declaration = feature;
  };
in
{
  tests = {
    contextualUser = builtins.isAttrs (
      lib.mkBridge {
        name = "link";
        host = "tools";
        user = contextualKey "alice";
      }
    );
    contextualRead = builtins.isAttrs (
      lib.mkFeature {
        name = "reader";
        nativeRequires = [ (contextualKey "networking") ];
        nativeWrites = [ "networking" ];
      }
    );
    contextualWrite = builtins.isAttrs (
      lib.mkFeature {
        name = "writer";
        nativeWrites = [ (contextualKey "networking") ];
      }
    );
    contextualSpecial = builtins.isAttrs (
      lib.mkFeature {
        name = "tools";
        specialRequires = [ (contextualKey "pkgs") ];
      }
    );
    contextualSystem =
      (evalConsumer "request.nix" { } [
        {
          sncs.homeConfigurations.demo = {
            host = "tools";
            system = contextualKey "x86_64-linux";
          };
        }
      ]).config.sncs.homeConfigurations.demo.system;
    contextualFeature = builtins.isAttrs (lib.mkFeature { name = contextual; });
    contextualReference = request contextual;
    contextualProvider =
      let
        source = evalConsumer "consumer.nix" { } [
          {
            sncs.providers = [
              {
                features = [
                  {
                    file = "context.nix";
                    name = contextual;
                    declaration.name = "source-host-laptop.nix";
                  }
                ];
              }
            ];
          }
        ];
      in
      (builtins.head source.config.sncs.registrations.features).name;
    literalName = builtins.isAttrs (lib.mkFeature { name = "source-host-laptop.nix"; });
    reservedHost = builtins.isAttrs (lib.mkHost (host // { name = "_private"; }));
    reservedFeature = builtins.isAttrs (lib.mkFeature { name = "_private"; });
    reservedInterface = builtins.isAttrs (lib.mkInterface { name = "_private"; });
    reservedInput = inputNamed "_private";
    reservedOutput = outputNamed "_private";
    emptyInterfaceField = inputNamed "";

    # The original conflict was with Nix's definition wrapper marker.
    typeMarkerInterface = builtins.isAttrs (lib.mkInterface { name = "_type"; });
    typeMarkerInput = inputNamed "_type";
    typeMarkerOutput = outputNamed "_type";

    reservedSelection = builtins.isAttrs (lib.mkHost (host // { features = [ "_private" ]; }));
    reservedRequirement = builtins.isAttrs (lib.mkFeature (feature // { requires = [ "_private" ]; }));
    reservedExtension = builtins.isAttrs (lib.mkFeature (feature // { extends = [ "_private" ]; }));
    reservedHostReference = request "_private";

    reservedLocalRecord =
      let
        source = evalConsumer "local.nix" { } [
          { sncs.localRegistrations.features = [ invalidRecord ]; }
        ];
      in
      (builtins.head source.config.flake.sncs.features).name;
    reservedProviderRecord =
      let
        source = evalConsumer "consumer.nix" { } [
          { sncs.providers = [ { features = [ (invalidRecord // { file = "provider.nix"; }) ]; } ]; }
        ];
      in
      builtins.attrNames source.config.sncs.catalog.feature;

    # A flake output key is not an SNCS identifier.
    underscoreOutput =
      let
        consumer = evalConsumer "publish.nix" { } [
          ../examples/features/source-host-laptop.nix
          (lib.mkHost (host // { features = [ "host-laptop" ]; }))
          { sncs.nixosConfigurations._demo.host = host.name; }
        ];
      in
      consumer.config.processedFlake.nixosConfigurations._demo.config.networking.hostName == "laptop";

    internalUnderscores =
      let
        entries =
          (evalConsumer "_source.nix" { } [
            (lib.mkHost (host // { features = [ feature.name ]; }))
            (lib.mkFeature (
              feature
              // {
                requires = [ interface.name ];
                extends = [ "other_data" ];
              }
            ))
            (lib.mkInterface (
              interface
              // {
                inputs.full_name.type = lib.types.str;
                outputs.display_name = {
                  type = lib.types.str;
                  value = data: data.full_name;
                };
              }
            ))
          ]).config.sncs.catalog;
      in
      request host.name == host.name
      && entries.host.work_box.declaration.features == [ feature.name ]
      && entries.feature.work_feature.declaration.requires == [ interface.name ]
      && entries.interface.work_data.declaration.outputs ? display_name;
  };
}
