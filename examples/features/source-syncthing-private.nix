{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "syncthing-peers";

  extends = [ "syncthing-private" ];

  extendModule = _: {
    syncthing-private.peers = {
      laptop = {
        id = import ./laptopId;
        shareDefault = true;
      };
      phone = {
        id = import ./phoneId;
        shareDefault = false;
      };
    };
  };
}
