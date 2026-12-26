{ inputs, ... }:

{

  imports = [
    inputs.flake-parts.flakeModules.flakeModules
    ./registrations.nix
    ./catalog.nix
    ./nixos.nix
  ];

}
