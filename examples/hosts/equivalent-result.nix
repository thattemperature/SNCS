# Design sketch of mkHost's result, not a public source module.

{ helpers }:

host:

# Preserve the feature list as supplied. resolveHostFeatures handles lookup
# and first-occurrence deduplication when this host is selected.
# A publication request, not this registration, triggers evaluation.
helpers.emitRegistration {
  kind = "host";
  inherit (host) name;
  declaration = host;
} [ ]
