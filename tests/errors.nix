# SPDX-FileCopyrightText: 2026 thattemperature <thattemperature@gmail.com>
# SPDX-License-Identifier: LGPL-3.0-or-later

# Literal substrings, in any order. Cases not listed here must return true.
# Context is part of the CLI diagnostic, not nix-unit's exception message.
let
  withContext = message: context: { inherit message context; };
in
{

  # authoring.nix
  featureCollision = [
    "defined multiple times"
    "flake.lib.mkFeature"
  ];
  hostCollision = [
    "defined multiple times"
    "flake.lib.mkHost"
  ];
  invalidHost = [
    "not of type"
    "declaration.features"
  ];
  invalidClass = [
    "not of type"
    "declaration.class"
  ];
  emptyName = [
    "not of type"
    "declaration.name"
  ];
  unrecognizedField = [
    "does not exist"
    "declaration.nativeWrite"
  ];
  invalidDeclaration = [
    "not of type"
    "declaration.nativeWrites"
  ];
  invalidCallback = [
    "not of type"
    "declaration.nixosModule"
  ];
  invalidFeatureName = [
    "not of type"
    "declaration.name"
  ];
  invalidSpecial = [
    "not of type"
    "declaration.specialRequires"
  ];
  noReadPermission = [ "SNCS: unmatched cannot read networking" ];
  blockedSpecialisation = [ "SNCS: unused cannot request specialisation" ];
  blockedUnused = [ "SNCS: forbidden cannot request _module" ];
  restrictedHostClass = [
    "not of type"
    "declaration.class"
    "homeManager"
  ];
  targetSpecificRoot = [ "SNCS: test cannot request exampleRoot" ];

  # registrations.nix
  invalidLocalExport = withContext [ "SNCS: test cannot request sncs" ] [ "export.nix" ];
  hostInFeatureList = [
    "does not exist"
    "sncs.localRegistrations.features"
    "declaration.class"
    "malformed.nix"
  ];
  featureInHostList = [
    "has no value defined"
    "sncs.localRegistrations.hosts"
    "declaration.class"
  ];
  duplicateFeatures = [
    "SNCS: duplicate feature test"
    "first.nix"
    "second.nix"
  ];
  customFeatureFactory = [
    "does not exist"
    "mkModule"
    "direct.nix"
  ];
  directBlocked = [ "SNCS: test cannot request image" ];
  directUndeclaredWrite = [ "SNCS: test cannot write networking" ];
  duplicateOneDefinition = [
    "SNCS: duplicate host machine"
    "malformed.nix"
  ];
  functionRegistration = [
    "not of type"
    "sncs.localRegistrations"
    "malformed.nix"
  ];
  functionDeclaration = [
    "not of type"
    "declaration"
    "malformed.nix"
  ];
  moduleSyntaxRegistration = [
    "not of type"
    "sncs.localRegistrations"
    "malformed.nix"
  ];
  moduleSyntaxDeclaration = [
    "not of type"
    "declaration"
    "malformed.nix"
  ];
  unselectedBlockedRead = [ "SNCS: test cannot request _module" ];
  unselectedPermissionFailure = [ "SNCS: test cannot read networking without nativeWrites" ];
  injectedSource = [
    "read-only"
    "file"
    "malformed.nix"
  ];
  nameMismatch = [
    "SNCS: registration name alias does not match declaration name test"
    "malformed.nix"
  ];
  missingDeclarationName = [
    "has no value defined"
    "declaration.name"
  ];
  wrongDeclarationCallback = [
    "not of type"
    "commonModule"
    "malformed.nix"
  ];
  wrongDeclarationList = [
    "not of type"
    "nativeWrites"
    "malformed.nix"
  ];
  unknownDeclarationField = [
    "does not exist"
    "declaration.typo"
    "malformed.nix"
  ];
  nonFunctionFactory = [
    "does not exist"
    "mkModule"
    "malformed.nix"
  ];
  unknownRegistrationField = [
    "does not exist"
    "extra"
    "malformed.nix"
  ];
  emptyRegistrationName = [
    "not of type"
    "name"
    "malformed.nix"
  ];
  missingRegistrationName = [
    "has no value defined"
    "sncs.localRegistrations.hosts"
    ".name"
  ];
  legacyKind = [
    "does not exist"
    "kind"
    "malformed.nix"
  ];
  invalidRegisteredClass = [
    "not of type"
    "declaration.class"
    "malformed.nix"
  ];
  hostFactory = [
    "does not exist"
    "mkModule"
    "malformed.nix"
  ];

  # providers.nix
  overrideRegistrations = [
    "read-only"
    "sncs.registrations"
  ];
  overrideCatalog = [
    "read-only"
    "sncs.catalog"
  ];
  missingProvider = [ "SNCS: unknown feature host-laptop for host work" ];
  duplicateProviders = [
    "SNCS: duplicate feature host-laptop"
    "source-host-laptop.nix"
    "other.nix"
  ];
  duplicateLocalHost = [
    "SNCS: duplicate host work"
    "local.nix"
    "B.nix"
  ];
  providerBlocked = withContext [ "SNCS: remote cannot request _module" ] [ "remote.nix" ];
  providerNameMismatch = [
    "SNCS: registration name wrong does not match declaration name remote"
    "remote.nix"
  ];
  providerFactory = [
    "does not exist"
    "sncs.providers"
    "mkModule"
  ];
  providerMissingFile = [
    "has no value defined"
    "sncs.providers"
    ".file"
  ];
  providerUnknownField = [
    "does not exist"
    "sncs.providers"
    "featurs"
  ];
  providerMalformedDeclaration = [
    "not of type"
    "sncs.providers"
    "declaration.nixosModule"
  ];
  providerHostMismatch = [
    "SNCS: registration name wrong does not match declaration name work"
    "B.nix"
  ];
  providerUndeclaredWrite = [ "SNCS: domain cannot write networking" ];

  # feature-modules.nix
  noWrite = [ "SNCS: bad cannot write networking" ];
  hiddenWrite = [ "SNCS: hidden cannot write networking" ];
  unsupportedWrapper = [ "SNCS: unsupported fragment wrapper in invalid-wrapper" ];
  unsupportedAfter = [ "SNCS: unsupported fragment wrapper in invalid-wrapper" ];
  unsupportedDefinition = [ "SNCS: unsupported fragment wrapper in invalid-wrapper" ];
  invalidFragment = [ "SNCS: invalid must return an attribute set" ];
  ignoredCollision = [ "SNCS: conflicting key lib" ];
  missingPackages = [ "attribute 'pkgs' missing" ];
  demandedNativeValue = [ "unused option was forced" ];

  # records.nix
  wrappedHost = [
    "SNCS constructor"
    "plain attribute set"
  ];
  wrappedFeature = [
    "SNCS constructor"
    "plain attribute set"
  ];
  wrappedInterface = [
    "SNCS constructor"
    "plain attribute set"
  ];
  wrappedNative = [
    "SNCS constructor"
    "plain attribute set"
  ];
  wrappedBridge = [
    "SNCS constructor"
    "plain attribute set"
  ];
  nestedHost = [
    "SNCS constructor"
    "plain attribute set"
  ];
  nestedProvider = [
    "SNCS attribute record"
    "sncs.providers"
    "declaration"
  ];
  nestedLocal = [
    "SNCS attribute record"
    "sncs.localRegistrations"
    "declaration"
  ];
  nestedNixosRequest = [
    "SNCS attribute record"
    "sncs.nixosConfigurations.demo"
  ];
  nestedHomeRequest = [
    "SNCS attribute record"
    "sncs.homeConfigurations.demo"
  ];

  # names.nix
  contextualUser = [
    "not of type"
    "declaration.user"
    "context-free"
  ];
  contextualRead = [
    "not of type"
    "declaration.nativeRequires"
    "context-free"
  ];
  contextualWrite = [
    "not of type"
    "declaration.nativeWrites"
    "context-free"
  ];
  contextualSpecial = [
    "not of type"
    "declaration.specialRequires"
    "context-free"
  ];
  contextualSystem = [
    "not of type"
    "sncs.homeConfigurations.demo.system"
    "context-free"
  ];
  contextualFeature = [
    "not of type"
    "declaration.name"
    "context-free"
  ];
  contextualReference = [
    "not of type"
    "sncs.nixosConfigurations._demo.host"
    "context-free"
  ];
  contextualProvider = [
    "not of type"
    "sncs.providers"
    ".features"
    ".name"
    "context-free"
  ];
  reservedHost = [
    "not of type"
    "declaration.name"
    "underscore"
  ];
  reservedFeature = [
    "not of type"
    "declaration.name"
    "underscore"
  ];
  reservedInterface = [
    "not of type"
    "declaration.name"
    "underscore"
  ];
  reservedInput = [
    "not of type"
    "declaration.inputs"
    "underscore"
  ];
  reservedOutput = [
    "not of type"
    "declaration.outputs"
    "underscore"
  ];
  emptyInterfaceField = [
    "not of type"
    "declaration.inputs"
    "non-empty"
  ];
  typeMarkerInterface = [
    "not of type"
    "declaration.name"
    "underscore"
  ];
  typeMarkerInput = [
    "not of type"
    "declaration.inputs"
    "underscore"
  ];
  typeMarkerOutput = [
    "not of type"
    "declaration.outputs"
    "underscore"
  ];
  reservedSelection = [
    "not of type"
    "declaration.features"
    "underscore"
  ];
  reservedRequirement = [
    "not of type"
    "declaration.requires"
    "underscore"
  ];
  reservedExtension = [
    "not of type"
    "declaration.extends"
    "underscore"
  ];
  reservedHostReference = [
    "not of type"
    "sncs.nixosConfigurations._demo.host"
    "underscore"
  ];
  reservedLocalRecord = [
    "not of type"
    "sncs.localRegistrations.features"
    ".name"
    "underscore"
  ];
  reservedProviderRecord = [
    "not of type"
    "sncs.providers"
    ".features"
    ".name"
    "underscore"
  ];

  # interfaces.nix
  duplicateInterface = [
    "SNCS: duplicate interface personal-information"
    "duplicate.nix"
    "source-personal-information.nix"
  ];
  badImportedInterface = [
    "not of type"
    "declaration.outputs.message.value"
    "sncs.providers"
  ];
  badInterfaceType = [
    "not of type"
    "declaration.inputs.field.type"
  ];
  missingOutputFunction = [
    "has no value defined"
    "declaration.outputs.message.value"
  ];
  overlappingInterfaces = [ "SNCS: both cannot require and extend shared" ];
  emptyRequirement = [
    "not of type"
    "declaration.requires"
  ];
  badExtendModule = [
    "not of type"
    "declaration.extendModule"
  ];
  badExtension = [
    "not of type"
    "declaration.extends"
  ];
  providerOverlap = withContext [ "SNCS: both cannot require and extend shared" ] [ "both.nix" ];
  interfaceSpecialCollision = [ "SNCS: conflicting key lib in test-feature" ];
  interfaceNativeCollision = [ "SNCS: conflicting key networking in test-feature" ];
  firstInterfaceRequester = [
    "SNCS: zulu requires unknown interface unavailable on nixos host machine"
  ];
  firstMissingInterface = [
    "SNCS: test-feature requires unknown interface zulu on nixos host machine"
  ];
  unknownInterface = [
    "SNCS: test-feature requires unknown interface missing-interface"
    "nixos"
    "machine"
  ];
  undeclaredContribution = [ "SNCS: test-feature cannot extend personal-information" ];

  # interface-modules.nix
  missingInput = [
    "has no value defined"
    "sncs.inputs.text.line"
  ];
  unknownInput = [
    "does not exist"
    "sncs.inputs.text.typo"
  ];
  privateWrite = [ "SNCS: intruder cannot write sncs" ];
  wrongInput = [
    "not of type"
    "sncs.inputs.text.line"
  ];
  wrongOutput = [
    "not of type"
    "sncs.outputs.text.message"
  ];
  readOnlyOutput = [
    "read-only"
    "sncs.outputs.text.message"
  ];
  hiddenContribution = [ "SNCS: hidden cannot extend unauthorized" ];
  orderedContribution = [ "SNCS: unsupported fragment wrapper in order" ];
  invalidContribution = [ "SNCS: invalid must return an attribute set" ];

  # native-modules.nix
  nativeProviderNoTargets =
    withContext
      [ "SNCS: native module empty" "at least one target" ]
      [ "source.nix" ];
  nativeProviderUnknown = [
    "does not exist"
    "sncs.providers"
    "declaration.typo"
  ];
  nativeRawProviderInvalid =
    withContext
      [ "not of type" "sncs.providers" "declaration.nixosModule" "42" ]
      [ "source.nix" ];
  nativeProviderInvalid = withContext [ "not of type" "42" ] [ "native module invalid" "export.nix" ];
  nativeMissing = [
    "SNCS: first requests unknown native module missing"
    "nixos host box"
  ];
  nativeOtherClass = [
    "SNCS: client requests native module other"
    "does not support nixos"
    "host box"
    "assembly.nix"
  ];
  nativeUnsupportedHome = [
    "SNCS: client requests native module system-only"
    "does not support homeManager"
    "host box"
    "assembly.nix"
  ];
  nativeThrowingSelection = [ "forced the unused Home Manager variant" ];
  nativeInvalidSelection = [
    "not of type"
    "declaration.nixosModule"
    "42"
  ];
  nativeRequestEmpty = [
    "not of type"
    "declaration.nativeImports"
    "non-empty"
  ];
  nativeRequestReserved = [
    "not of type"
    "declaration.nativeImports"
    "underscore"
  ];
  nativeRequestFunction = [
    "not of type"
    "declaration.nativeImports"
  ];
  nativeRequestModule = [
    "not of type"
    "declaration.nativeImports"
  ];
  nativeRequestPath = [
    "not of type"
    "declaration.nativeImports"
  ];
  nativeDisjointDuplicate = [
    "SNCS: duplicate native module driver"
    "local.nix"
    "export.nix"
  ];
  nativeDuplicate = [
    "SNCS: duplicate native module driver"
    "duplicate.nix"
    "export.nix"
  ];
  nativeDuplicateNixos = [
    "SNCS: duplicate native module driver"
    "source.nix"
    "other.nix"
  ];
  nativeEmptyLocal =
    withContext
      [ "SNCS: native module empty" "at least one target" ]
      [ "local.nix" ];
  nativeProviderMismatch = [
    "SNCS: registration name other"
    "driver"
    "source.nix"
  ];
  nativeMissingName = [
    "has no value defined"
    "declaration.name"
  ];
  nativeMissingTarget = [
    "SNCS: native module missing"
    "at least one target"
  ];
  nativeInvalidName = [
    "not of type"
    "declaration.name"
  ];
  nativeUnknownField = [
    "does not exist"
    "declaration.typo"
  ];

  # native-publication.nix
  nativeNoImplicitWrite = [ "SNCS: client cannot write driver" ];

  # publication.nix
  nixosRejectPkgs = [
    "does not exist"
    "sncs.nixosConfigurations.demo.pkgs"
  ];
  nixosRejectModule = [
    "not of type"
    "sncs.nixosConfigurations.demo"
    "SNCS attribute record"
    "_module"
  ];
  missingHost = [ "SNCS: unknown host example" ];
  wrongClass = [ "SNCS: expected nixos host example" ];
  duplicateHosts = [
    "SNCS: duplicate host example"
    "alpha"
    "beta"
  ];
  missingFeature = [ "SNCS: unknown feature host-laptop for host example" ];
  blocked = [ "SNCS: blocked cannot request home-manager" ];
  unknownNativeOption = [
    "does not exist"
    "missingSNCSOption"
  ];

  # home-publication.nix
  homeMissingFeature = [ "SNCS: unknown feature missing for host standalone" ];
  homeMissingNative = [
    "SNCS: reader requests unknown native module absent on homeManager host standalone"
  ];
  homeWrongTarget = [
    "SNCS: reader requests native module other"
    "does not support homeManager"
    "homes.nix"
  ];
  homeHostSystem = [
    "does not exist"
    "declaration.system"
  ];
  homeSubmodule = [ "SNCS: reserved cannot request submoduleSupport" ];
  homeUninstall = [ "SNCS: reserved cannot request uninstall" ];
  homeFiles = [ "SNCS: reserved cannot request home-files" ];
  homeForbiddenWrite = [ "SNCS: unlisted cannot write home" ];
  homeConflict = [
    "defined multiple times"
    "flake.homeConfigurations.demo"
  ];
  homeOfficialConflict = [
    "defined multiple times"
    "flake.homeConfigurations.demo"
  ];
  duplicateHomeCatalog = [ "SNCS: duplicate host standalone" ];
  homeUnknown = [ "SNCS: unknown host absent for demo" ];
  homeClass = [ "SNCS: expected homeManager host standalone for demo" ];
  homeMissingHost = [
    "has no value defined"
    "sncs.homeConfigurations.demo.host"
  ];
  homeMissingSystem = [
    "has no value defined"
    "sncs.homeConfigurations.demo.system"
  ];
  homeResetAssertions = [
    "SNCS: platform mismatch in home demo"
    "expected x86_64-linux"
    "got aarch64-linux"
  ];
  homeChangedPlatform = [
    "SNCS: platform mismatch in home demo"
    "expected x86_64-linux"
    "got aarch64-linux"
  ];
  homeForcedPlatform = [
    "SNCS: platform mismatch in home demo"
    "expected x86_64-linux"
    "got aarch64-linux"
  ];
  homeInvalidSystem = [ "SNCS: unsupported system not-a-platform for demo" ];
  homeEmptySystem = [
    "not of type"
    "sncs.homeConfigurations.demo.system"
  ];
  homeRejectPkgs = [
    "does not exist"
    "sncs.homeConfigurations.demo.pkgs"
  ];
  homeRejectModule = [
    "not of type"
    "sncs.homeConfigurations.demo"
    "SNCS attribute record"
    "_module"
  ];
  homeRejectArgs = [
    "does not exist"
    "sncs.homeConfigurations.demo.extraSpecialArgs"
  ];
  homeReservedHost = [
    "not of type"
    "sncs.homeConfigurations.demo.host"
    "underscore"
  ];

  # bridges.nix
  bridgeMissingName = [
    "has no value defined"
    "declaration.name"
  ];
  bridgeInvalidList = [
    "not of type"
    "declaration.forward"
  ];
  bridgeContextualProvider = [
    "not of type"
    "sncs.providers"
    ".user"
    "context-free"
  ];
  bridgeRawUser = [
    "not of type"
    "declaration.user"
    "sncs.providers"
  ];
  bridgeRawRecord = [
    "does not exist"
    "isBridge"
    "sncs.providers"
  ];
  bridgeRawName = [
    "not of type"
    "declaration.host"
    "underscore"
  ];
  bridgeMissingUser = [
    "has no value defined"
    "declaration.user"
  ];
  bridgeMissingHost = [
    "has no value defined"
    "declaration.host"
  ];
  bridgeUnknownField = [
    "does not exist"
    "declaration.requires"
  ];
  bridgeModule = [
    "not of type"
    "SNCS attribute record"
    "_module"
  ];
  bridgeBadName = [
    "not of type"
    "declaration.name"
    "underscore"
  ];
  bridgeBadHost = [
    "not of type"
    "declaration.host"
    "non-empty"
  ];
  bridgeBadForward = [
    "not of type"
    "declaration.forward"
    "underscore"
  ];
  bridgeEmptyUser = [
    "not of type"
    "declaration.user"
    "non-empty"
  ];
  bridgeRawMissing = [
    "has no value defined"
    "sncs.providers"
    "declaration.user"
  ];
  bridgeRawUnknown = [
    "does not exist"
    "sncs.providers"
    "declaration.option"
  ];
  bridgeRawModule = [
    "not of type"
    "sncs.providers"
    "_module"
  ];
  bridgeRawMismatch = [
    "does not match declaration name other"
    "raw.nix"
  ];
  bridgeRawForward = [
    "not of type"
    "sncs.providers"
    "declaration.forward"
  ];
  bridgeDuplicate = [
    "duplicate bridge alice-home"
    "raw.nix"
    "provider.nix"
  ];
  bridgeCollision = [
    "SNCS: duplicate feature"
    "alice-home"
    "feature.nix"
    "provider.nix"
  ];

  # embedded.nix
  bridgeUnknownChild = [
    "SNCS: unknown host tools"
    "alice-home"
    "provider.nix"
  ];
  bridgeWrongHost = [
    "SNCS: expected homeManager host tools"
    "alice-home"
    "provider.nix"
  ];
  bridgeDoubleUser = [
    "SNCS: bridges alice-home"
    "again"
    "provider.nix"
    "parent.nix"
    "same user alice on host box"
  ];
  bridgeNested = [
    "SNCS:"
    "cannot select bridge alice-home"
    "tools"
  ];
  bridgeMissingFeature = [ "SNCS: unknown feature unknown for host tools" ];
  bridgeChildBlocked = [ "SNCS: blocked cannot request uninstall" ];
  bridgeStandalone = [
    "SNCS:"
    "cannot select bridge alice-home"
    "tools"
  ];
  bridgeDuplicateLogin = [
    "SNCS: duplicate username alice"
    "alice-home"
    "alias-home"
  ];
  bridgeIdentityConflict = [
    "conflicting definition values"
    "home-manager.users.alice.home.username"
  ];

  # forwarding.nix
  bridgeFirstMissing = [ "SNCS: ordered requires unknown interface zulu on nixos host box" ];
  bridgeFirst = [
    "SNCS: link requires unknown interface message"
    "nixos host box"
  ];
  featureFirst = [
    "SNCS: ordinary requires unknown interface message"
    "nixos host box"
  ];
  forwardedWrite = [
    "SNCS: writer cannot extend forwarded interface message"
    "user alice"
  ];
  forwardedUnreadWrite = [
    "SNCS: writer cannot extend forwarded interface message"
    "user alice"
  ];
  forwardedWrappedWrite = [
    "SNCS: writer cannot extend forwarded interface message"
    "user alice"
  ];
  forwardedOverride = [
    "read-only"
    "home-manager.users.alice.sncs.outputs.message.greeting"
  ];
  forwardedNoFallback = [
    "has no value defined"
    "sncs.inputs.message.text"
  ];
}
