# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "thattemperature-personal";

  extends = [ "personal-information" ];

  # Syncthing only reads primary-name, so belongings can stay undefined.
  extendModule = _: {
    personal-information.primary-name = "thattemperature";
  };

}
