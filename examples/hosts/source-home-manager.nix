{ inputs, ... }:

inputs.sncs.lib.mkHost {

  name = "thattemperature";
  class = "homeManager";

  features = [
    "home-thattemperature"
    "basic-settings"

    "syncthing"
    "cli-tools"

    # If work standalone, add these features
    # "thattemperature-personal"
    # "syncthing-peers"
    # "agenix-syncthing"
  ];

}
