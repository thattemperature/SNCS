# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

{
  inputs,
  self,
  lib,
  ...
}:
let
  inherit (inputs) flake-parts nixpkgs;
  suite =
    flake-parts.lib.evalFlakeModule
      {
        inputs = {
          inherit nixpkgs flake-parts;
          sncs = self;
          self = suite.config.flake;
        };
        moduleLocation = "SNCS tests";
      }
      {
        imports = [ ./suite.nix ];
      };
  cases = suite.config.tests;

  errors = import ./errors.nix;
  unknown = lib.subtractLists (builtins.attrNames cases) (builtins.attrNames errors);

  # An empty pattern would accept any evaluation failure.
  validLabels = labels: labels != [ ] && lib.all lib.types.nonEmptyStr.check labels;
  validate =
    name: error:
    let
      message = error.message or error;
      context = error.context or [ ];
    in
    if validLabels message && (!(error ? context) || validLabels context) then
      { inherit message context; }
    else
      throw "Empty diagnostic expectation for ${name}";
  expectations = lib.mapAttrs validate errors;
  traceCases = lib.filterAttrs (_: error: error.context != [ ]) expectations;

  # Each lookahead searches the whole message, including across line breaks.
  containsAll = labels: "^" + lib.concatMapStrings (s: "(?=[\\s\\S]*${lib.escapeRegex s})") labels;
  test =
    name: expr:
    let
      expectation =
        if expectations ? ${name} then
          { expectedError.msg = containsAll expectations.${name}.message; }
        else
          { expected = true; };
    in
    lib.nameValuePair "test_${name}" (expectation // { inherit expr; });

  # Pass the locked sources explicitly: the sandbox cannot fetch flake inputs.
  overrides = lib.concatMapStringsSep " " (name: "--override-input ${name} path:${inputs.${name}}") [
    "nixpkgs"
    "flake-parts"
    "home-manager"
  ];

  # nix-unit matches the primary error only. Check source labels in the full
  # diagnostic using the same expression and all its original expectations.
  contextCheck = name: error: ''
    caseName=${lib.escapeShellArg name}
    if diagnostic=$(nix eval --offline --json ${overrides} ".#tests.test_$caseName.expr" 2>&1); then
      echo "$caseName: expected an evaluation error" >&2
      exit 1
    fi
    for label in ${lib.escapeShellArgs ([ "error:" ] ++ error.message ++ error.context)}; do
      if [[ $diagnostic != *"$label"* ]]; then
        printf '%s\n' "$caseName: missing $label" "$diagnostic" >&2
        exit 1
      fi
    done
    echo "PASS $caseName (diagnostic context)"
  '';
in
{
  systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];
  flake.tests =
    if cases == { } then
      throw "Empty SNCS test suite"
    else if
      !lib.all (name: builtins.match "[a-zA-Z0-9_-]+" name != null) (builtins.attrNames cases)
    then
      throw "SNCS test names must be simple attribute names"
    else if unknown != [ ] then
      throw "Unknown SNCS tests: ${lib.concatStringsSep ", " unknown}"
    else
      lib.mapAttrs' test cases;

  perSystem = { pkgs, ... }: {
    checks.sncs =
      pkgs.runCommand "sncs-tests"
        {
          nativeBuildInputs = [
            pkgs.nix-unit
            pkgs.nix
          ];
        }
        ''
          set -euo pipefail
          export HOME=$TMPDIR
          export NIX_CONFIG="experimental-features = nix-command flakes"
          export NIX_REMOTE="$TMPDIR/store"
          cd ${self}
          nix-unit --extra-experimental-features flakes ${overrides} --flake .#tests
          ${lib.concatStringsSep "\n" (lib.mapAttrsToList contextCheck traceCases)}
          touch "''${out:?}"
        '';
  };
}
