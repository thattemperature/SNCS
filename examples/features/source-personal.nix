{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "thattemperature-personal";

  extends = [ "personal-information" ];

  # Syncthing only reads primary-name, so belongings can stay undefined.
  extendModule = _: {
    personal-information.primary-name = "thattemperature";
  };

}
