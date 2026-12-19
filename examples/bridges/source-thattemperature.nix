{ inputs, ... }:

inputs.sncs.lib.mkBridge {

  name = "thattemperature";

  # Look up a Home Manager host definition, not an evaluated configuration.
  host = "thattemperature";
  user = "thattemperature";

  # Personal information and peer settings stay local to the home.
  forward = [
    "personal-information"
    "syncthing-private"
    "syncthing-secrets"
  ];

}
