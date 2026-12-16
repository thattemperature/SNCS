{ inputs, ... }:

let
  inherit (inputs.nixpkgs) lib;
in
{

  options.flake = {

    mkLib = lib.mkOption {
      type = with lib.types; functionTo (attrsOf (functionTo raw));
      default = _: { };
    };

    lib = lib.mkOption {
      type = with lib.types; attrsOf (functionTo raw);
      default = { };
    };

  };

}
