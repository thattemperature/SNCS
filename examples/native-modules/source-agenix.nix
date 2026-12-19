{ inputs, ... }:

inputs.sncs.lib.mkNativeModule {

  name = "agenix";

  nixosModule = inputs.agenix.nixosModules.default;
  homeManagerModule = inputs.agenix.homeManagerModules.default;

}
