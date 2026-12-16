{ inputs, self, ... }:

{

  imports = [ ];

  flake.lib = self.mkLib { inherit (inputs.nixpkgs) lib; };
}
