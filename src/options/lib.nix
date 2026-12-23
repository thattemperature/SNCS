{ lib, ... }:

let

  libraryType = lib.types.lazyAttrsOf lib.types.raw;

in

{

  options.flake = {

    mkLib = lib.mkOption {
      type = lib.types.functionTo libraryType;
      description = "Extend a caller-supplied Nixpkgs library with the SNCS constructors.";
    };

    lib = lib.mkOption {
      type = libraryType;
      description = "SNCS authoring library using the pinned Nixpkgs.";
    };
  };

}
