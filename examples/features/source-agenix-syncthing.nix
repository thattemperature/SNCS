# Register agenix in this flake (see ../native-modules/source-agenix.nix).
# When NixOS forwards the paths to a home, set owner to the receiving user.
# For standalone Home Manager, supply e.g. /run/user/1000/agenix for UID 1000.

{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "agenix-syncthing";

  nativeImports = [ "agenix" ];
  nativeRequires = [ "age" ];
  nativeWrites = [ "age" ];
  extends = [ "syncthing-secrets" ];

  commonModule = _: {
    age.secrets = {
      syncthing-key.file = ./key.age;
      syncthing-cert.file = ./cert.age;
      syncthing-gui-password.file = ./gui-password.age;
    };
  };

  # Use the final paths, including any host overrides.
  extendModule = requires: {
    syncthing-secrets = {
      key = requires.age.secrets.syncthing-key.path;
      cert = requires.age.secrets.syncthing-cert.path;
      gui-password = requires.age.secrets.syncthing-gui-password.path;
    };
  };
}
