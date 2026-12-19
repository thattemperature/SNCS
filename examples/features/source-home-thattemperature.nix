{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "home-thattemperature";

  nativeWrites = [ "home" ];

  homeManagerModule = _: {
    home = {
      username = "thattemperature";
      homeDirectory = "/home/thattemperature";
    };
  };

}
