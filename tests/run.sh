#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

passed=()

evaluate() {
  nix eval --impure --json --file tests/default.nix "$1"
}

check() {
  local result
  if ! result=$(evaluate "$1") || [[ $result != true ]]; then
    printf 'FAIL %s: %s\n' "$1" "$result" >&2
    exit 1
  fi
  passed+=("$1")
  printf 'PASS %s\n' "$1"
}

reject() {
  local result
  if result=$(evaluate "$1" 2>&1) || [[ $result != *"error:"* || $result != *"$2"* ]]; then
    printf 'FAIL %s: expected %s, got %s\n' "$1" "$2" "$result" >&2
    exit 1
  fi
  local label
  for label in "${@:3}"; do
    if [[ $result != *"$label"* ]]; then
      printf 'FAIL %s: missing %s in diagnostic: %s\n' "$1" "$label" "$result" >&2
      exit 1
    fi
  done
  passed+=("$1")
  printf 'PASS %s\n' "$1"
}

# authoring.nix
check nixosLeaf
check registrationsLeaf
check consumerOptions
check noImplicitModules
check explicitModules
check hostLeaf
check featureLeaf
check interfaceLeaf
check privateHelpers
check mergedLibrary
check lazyLibrary
check libraryEnumeration
reject featureCollision 'defined multiple times' flake.lib.mkFeature
reject hostCollision 'defined multiple times' flake.lib.mkHost
check library
reject invalidHost 'not of type' declaration.features
reject invalidClass 'not of type' declaration.class
reject emptyName 'not of type' declaration.name
reject unrecognizedField 'does not exist' declaration.nativeWrite
reject invalidDeclaration 'not of type' declaration.nativeWrites
reject invalidCallback 'not of type' declaration.nixosModule
reject invalidFeatureName 'not of type' declaration.name
reject invalidSpecial 'not of type' declaration.specialRequires
reject noReadPermission 'SNCS: unmatched cannot read networking'
reject blockedUnused 'SNCS: forbidden cannot request _module'
reject restrictedHostClass 'not of type' declaration.class homeManager
reject targetSpecificRoot 'SNCS: test cannot request exampleRoot'
check assembledFeatures
check featureOrder

# registrations.nix
check registrationSchemas
reject invalidLocalExport 'SNCS: test cannot request sncs' export.nix
check emptyRegistrations
reject hostInFeatureList 'does not exist' sncs.localRegistrations.features declaration.class malformed.nix
reject featureInHostList 'has no value defined' sncs.localRegistrations.hosts declaration.class
reject duplicateFeatures 'SNCS: duplicate feature test' first.nix second.nix
check separateRegistrations
reject customFeatureFactory 'does not exist' mkModule direct.nix
reject directBlocked 'SNCS: test cannot request specialisation'
reject directUndeclaredWrite 'SNCS: test cannot write networking'
check directFeature
check nameNamespaces
reject duplicateOneDefinition 'SNCS: duplicate host machine' malformed.nix
check normalizedDefaults
check recordLocations
reject functionRegistration 'not of type' sncs.localRegistrations malformed.nix
reject functionDeclaration 'not of type' declaration malformed.nix
reject moduleSyntaxRegistration 'not of type' sncs.localRegistrations malformed.nix
reject moduleSyntaxDeclaration 'not of type' declaration malformed.nix
check lazyDirectCallback
check emptyHostFeatures
reject unselectedBlockedRead 'SNCS: test cannot request _module'
reject unselectedPermissionFailure 'SNCS: test cannot read networking without nativeWrites'
reject injectedSource 'read-only' file malformed.nix
reject nameMismatch 'SNCS: registration name alias does not match declaration name test' malformed.nix
reject missingDeclarationName 'has no value defined' declaration.name
reject wrongDeclarationCallback 'not of type' commonModule malformed.nix
reject wrongDeclarationList 'not of type' nativeWrites malformed.nix
reject unknownDeclarationField 'does not exist' declaration.typo malformed.nix
reject nonFunctionFactory 'does not exist' mkModule malformed.nix
reject unknownRegistrationField 'does not exist' extra malformed.nix
reject emptyRegistrationName 'not of type' name malformed.nix
reject missingRegistrationName 'has no value defined' sncs.localRegistrations.hosts .name
reject legacyKind 'does not exist' kind malformed.nix
reject invalidRegisteredClass 'not of type' declaration.class malformed.nix
reject hostFactory 'does not exist' mkModule malformed.nix

# providers.nix
check combinedRegistrations
check sharedCatalog
reject overrideRegistrations 'read-only' sncs.registrations
reject overrideCatalog 'read-only' sncs.catalog
check providerLocalOnly
check explicitProviders
reject missingProvider 'SNCS: unknown feature host-laptop for host work'
reject duplicateProviders 'SNCS: duplicate feature host-laptop' source-host-laptop.nix other.nix
reject duplicateLocalHost 'SNCS: duplicate host work' local.nix B.nix
reject providerBlocked 'SNCS: remote cannot request _module' remote.nix
reject providerNameMismatch 'SNCS: registration name wrong does not match declaration name remote' remote.nix
reject providerFactory 'does not exist' sncs.providers mkModule
reject providerMissingFile 'has no value defined' sncs.providers .file
check emptyProvider
check partialProviders
reject providerUnknownField 'does not exist' sncs.providers featurs
reject providerMalformedDeclaration 'not of type' sncs.providers declaration.nixosModule
reject providerHostMismatch 'SNCS: registration name wrong does not match declaration name work' B.nix
check providerLazyCallback
reject providerUndeclaredWrite 'SNCS: domain cannot write networking'
check providerPublication
check providerExport

# feature-modules.nix
reject noWrite 'SNCS: bad cannot write networking'
check common
check wrapped
check disabledWrite
check orderedValue
reject hiddenWrite 'SNCS: hidden cannot write networking'
reject unsupportedWrapper 'SNCS: unsupported fragment wrapper in invalid-wrapper'
reject unsupportedAfter 'SNCS: unsupported fragment wrapper in invalid-wrapper'
reject unsupportedDefinition 'SNCS: unsupported fragment wrapper in invalid-wrapper'
reject invalidFragment 'SNCS: invalid must return an attribute set'
check nativeRead
check nativeUnderscore
reject ignoredCollision 'SNCS: conflicting key lib'
check packageKey
reject missingPackages "attribute 'pkgs' missing"
check missingRootFallback
check lazyNativeValue
reject demandedNativeValue 'unused option was forced'

# names.nix
reject reservedHost 'not of type' declaration.name underscore
reject reservedFeature 'not of type' declaration.name underscore
reject reservedInterface 'not of type' declaration.name underscore
reject reservedInput 'not of type' declaration.inputs underscore
reject reservedOutput 'not of type' declaration.outputs underscore
reject emptyInterfaceField 'not of type' declaration.inputs non-empty
reject typeMarkerInterface 'not of type' declaration.name underscore
reject typeMarkerInput 'not of type' declaration.inputs underscore
reject typeMarkerOutput 'not of type' declaration.outputs underscore
reject reservedSelection 'not of type' declaration.features underscore
reject reservedRequirement 'not of type' declaration.requires underscore
reject reservedExtension 'not of type' declaration.extends underscore
reject reservedHostReference 'not of type' sncs.nixosConfigurations._demo.host underscore
reject reservedLocalRecord 'not of type' sncs.localRegistrations.features .name underscore
reject reservedProviderRecord 'not of type' sncs.providers .features .name underscore
check underscoreOutput
check internalUnderscores

# interfaces.nix
check interfacePublication
check interfaceSource
reject duplicateInterface 'SNCS: duplicate interface personal-information' duplicate.nix source-personal-information.nix
reject badImportedInterface 'not of type' declaration.outputs.message.value sncs.providers
check submoduleInterface
reject badInterfaceType 'not of type' declaration.inputs.field.type
reject missingOutputFunction 'has no value defined' declaration.outputs.message.value
reject overlappingInterfaces 'SNCS: both cannot require and extend shared'
check unselectedRequirement
reject emptyRequirement 'not of type' declaration.requires
reject badExtendModule 'not of type' declaration.extendModule
reject badExtension 'not of type' declaration.extends
reject unsupportedNativeImports 'does not exist' declaration.nativeImports
reject providerOverlap 'SNCS: both cannot require and extend shared' both.nix
reject interfaceSpecialCollision 'SNCS: conflicting key lib in test-feature'
reject interfaceNativeCollision 'SNCS: conflicting key networking in test-feature'
reject unknownInterface 'SNCS: test-feature requires unknown interface missing-interface' nixos machine
reject undeclaredContribution 'SNCS: test-feature cannot extend personal-information'

# interface-modules.nix
reject missingInput 'has no value defined' sncs.inputs.text.line
check mixedContributions
reject unknownInput 'does not exist' sncs.inputs.text.typo
reject privateWrite 'SNCS: intruder cannot write sncs'
check emptyInputs
check mergedInputs
check underscorePayload
reject wrongInput 'not of type' sncs.inputs.text.line
reject wrongOutput 'not of type' sncs.outputs.text.message
reject readOnlyOutput 'read-only' sncs.outputs.text.message
check inactiveContributions
check interfaceProjection
check interfaceCycle
check wrappedContribution
reject hiddenContribution 'SNCS: hidden cannot extend unauthorized'
reject orderedContribution 'SNCS: unsupported fragment wrapper in order'
reject invalidContribution 'SNCS: invalid must return an attribute set'

# publication.nix
check registrationOnly
reject missingHost 'SNCS: unknown host example'
reject wrongClass 'SNCS: expected nixos host example'
reject duplicateHosts 'SNCS: duplicate host example' alpha beta
reject missingFeature 'SNCS: unknown feature host-laptop for host example'
check lazyCallback
check unselectedBlockedFeature
check featureLocation
check laptop
reject blocked 'SNCS: blocked cannot request home-manager'
reject unknownNativeOption 'does not exist' missingSNCSOption
check specialArguments
check duplicateRequest
check derivation

# Enumerating names does not force the expected failures. Keep duplicates
# in the sorted runner output so skipped and repeated cases both fail.
declared=$(nix eval --impure --raw --file tests/default.nix \
  --apply 'tests: builtins.concatStringsSep "\n" (builtins.attrNames tests)')
if [[ -z $declared ]]; then
  printf 'FAIL: no tests declared\n' >&2
  exit 1
fi
actual=$(printf '%s\n' "${passed[@]}" | LC_ALL=C sort)
diff -u --label declared --label executed <(printf '%s\n' "$declared") <(printf '%s\n' "$actual")
printf 'Passed all %d tests.\n' "${#passed[@]}"
