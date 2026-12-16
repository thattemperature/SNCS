{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "thattemperature-personal";

  extends =
    interfaces: with interfaces; [
      personal-information
    ];

  extendModule = requires: {
    personal-information.primary-name = "thattemperature";
  };

}
