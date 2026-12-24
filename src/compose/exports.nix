{ inputs, ... }:

{

  imports = [ inputs.flake-parts.flakeModules.flakeModules ];

  flake.flakeModules.default.imports = [ inputs.flake-parts.flakeModules.modules ];

}
