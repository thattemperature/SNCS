{ lib, ... }:

{

  options.flake.lib = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
    description = "SNCS constructors and the pinned Nixpkgs library.";
  };

}
