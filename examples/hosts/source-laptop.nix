{ inputs, ... }:

inputs.sncs.lib.mkHost {

  name = "laptop";
  class = "nixos";

  features = [
    "host-laptop"
    "basic-settings"

    "thattemperature-personal"
    "syncthing-peers"
    "agenix-syncthing"

    "thattemperature"
  ];

}
