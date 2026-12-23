# Design sketch of mkFeature's registration, not a public source module.
# Assembly generates the guarded module from the validated declaration.

{ helpers, ... }:

rawFeature:

let

  feature = helpers.normalizeFeatureDeclaration rawFeature;

in

helpers.emitRegistration "features" {
  inherit (feature) name;
  declaration = feature;
} [ ]
