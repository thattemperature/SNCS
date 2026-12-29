# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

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
        "specialisation"
      ];

      # Additional restrictions once the target class is known.
      nixos = [
        "home-manager"
        "image"
      ];

      homeManager = [
        "submoduleSupport"
        "uninstall"
        "home-files"
      ];
    };
  };

}
