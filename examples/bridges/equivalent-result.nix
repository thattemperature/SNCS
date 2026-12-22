# Design sketch of mkBridge's result, not a public source module.
{ helpers }:
bridge@{
  name,
  host,
  user,
  forward,
}:
# A bridge occupies the feature namespace but does not yet have a native
# module to export. The child's host definition may be in another flake.
helpers.emitRegistration {
  kind = "bridge";
  inherit name;
  declaration = bridge // {
    class = "nixos";
    requires = forward;
  };
} [ ]

# Later, assembleHostModules replaces this selected bridge in place:
#   binding = (resolveHostBridges catalogs nixosHost orderedFeatures).${name};
#   childModules = assembleHostModules catalogs evaluatorModules {
#     host = binding.childHost;
#     forwardedNames = binding.forward;
#     user = binding.user;
#   };
#   nativeModule = mkBridgeModule binding childModules;
# Its trusted NixOS configuration has the shape:
#   home-manager.useGlobalPkgs = true;
#   home-manager.users.${binding.user}.imports = childModules;
# Each child feature closes over this user's routing data.
