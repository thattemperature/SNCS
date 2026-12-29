# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: 0BSD

{ inputs, ... }:

inputs.sncs.lib.mkFeature {

  name = "cli-tools";

  specialRequires = [
    "pkgs"
    "lib"
  ];
  nativeWrites = [ "home" ];

  homeManagerModule = requires: {
    home.packages = [
      requires.pkgs.ripgrep
    ]
    ++ requires.lib.optional requires.pkgs.stdenv.hostPlatform.isLinux requires.pkgs.strace;
  };

}
