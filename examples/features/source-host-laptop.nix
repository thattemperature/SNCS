{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "host-laptop";

  nativeWrites = [
    "networking"
    "nixpkgs"
  ];

  nixosModule = _: {
    # A real machine also needs boot and filesystem settings.
    networking.hostName = "laptop";
    nixpkgs.hostPlatform = "x86_64-linux";
  };

}
