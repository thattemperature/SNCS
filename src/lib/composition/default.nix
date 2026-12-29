# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{

  imports = [
    ./assemble-host-modules.nix
    ./catalog.nix
    ./resolve-host.nix
    ./resolve-host-dependencies.nix
    ./resolve-host-features.nix
    ./validation.nix
  ];

}
