{ ... }:

{

  sncsInternal.var = {

    supportedTargetClasses = [
      "nixos"
      "homeManager"
    ];

    blockedNativeRoots = {

      # Checked at declaration time, before a host selects the feature.
      common = [
        "_module"
        "sncs"
      ];

      # Additional restrictions once the target class is known.
      nixos = [
        "home-manager"
        "specialisation"
        "image"
      ];

      homeManager = [ ];
    };
  };

}
