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
  bridge = {
    name = "alice-home";
    host = "personal";
    user = "alice";
  };
  source = consumerOutputs "provider.nix" { } [ (lib.mkBridge bridge) ];
  consume = providers: (evalConsumer "consumer.nix" { } [ { sncs.providers = providers; } ]).config;
  imported = consume [ source.sncs ];
  check = attrs: builtins.isAttrs (lib.mkBridge attrs);
  raw = declaration: {
    name = bridge.name;
    inherit declaration;
    file = "raw.nix";
  };
  provided = record: (consume [ { bridges = [ record ]; } ]).sncs.catalog.feature.${bridge.name}.name;
  duplicate =
    other:
    builtins.attrNames
      (consume [
        source.sncs
        other
      ]).flake.nixosConfigurations;
in
{
  tests = {
    bridgeMissingName = check (removeAttrs bridge [ "name" ]);
    bridgeInvalidList = check (bridge // { forward = "message"; });
    bridgeUnderscoreUser = provided (raw (bridge // { user = "_alice"; })) == bridge.name;
    bridgeContextualProvider = provided (
      raw (
        bridge
        // {
          user = builtins.baseNameOf "${inputs.sncs}/alice";
        }
      )
    );
    bridgeRawUser = provided (raw (bridge // { user = ""; }));
    bridgeRawRecord = provided ((raw bridge) // { isBridge = false; });
    bridgeRawName = provided (raw (bridge // { host = "_invalid"; }));
    bridgeMissingUser = check (removeAttrs bridge [ "user" ]);
    bridgeMissingHost = check (removeAttrs bridge [ "host" ]);
    bridgeUnknownField = check (bridge // { requires = [ ]; });
    bridgeModule = check (bridge // { _module.check = false; });
    bridgeBadName = check (bridge // { name = "_link"; });
    bridgeBadHost = check (bridge // { host = ""; });
    bridgeBadForward = check (bridge // { forward = [ "_private" ]; });
    bridgeEmptyUser = check (bridge // { user = ""; });
    bridgeRaw = provided (raw bridge) == bridge.name;
    bridgeRawMissing = provided (raw (removeAttrs bridge [ "user" ]));
    bridgeRawUnknown = provided (raw (bridge // { option = true; }));
    bridgeRawModule = provided (raw (bridge // { _module.check = false; }));
    bridgeRawMismatch = provided (raw (bridge // { name = "other"; }));
    bridgeRawForward = provided (raw (bridge // { forward = [ "" ]; }));
    bridgeDuplicate = duplicate { bridges = [ (raw (bridge // { user = "bob"; })) ]; };
    bridgeCollision =
      duplicate
        (consumerOutputs "feature.nix" { } [ (lib.mkFeature { inherit (bridge) name; }) ]).sncs;

    bridgeRegistration =
      let
        record = builtins.head imported.sncs.registrations.bridges;
      in
      !(record ? isBridge)
      && record.file == "provider.nix"
      && record.name == bridge.name
      && record.declaration == bridge // { forward = [ ]; }
      && imported.flake.sncs.bridges == [ ]
      && source.sncs.features == [ ];
  };
}
