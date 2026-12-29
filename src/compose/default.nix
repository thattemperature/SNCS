# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{ inputs, ... }:

{

  imports = [
    inputs.flake-parts.flakeModules.flakeModules
    ./registrations.nix
    ./catalog.nix
    ./nixos.nix
    ./home-manager.nix
  ];

}
