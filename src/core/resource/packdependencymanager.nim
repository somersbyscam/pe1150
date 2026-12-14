import api

const ignoredDependency = "5b67af6e-570c-4143-90ac-8be5ef2590e0"

proc getMissingDependencyIdentities(T: typedesc[PackDependencyManager], item: PackContentItem): seq[PackIdVersion] {.impl: "packdependencymanager_getMissingDependencyIdentities".} =
  let dependencies = item.manifest.getDependentPackIdentities()
  for dependency in dependencies:
    if dependency.id.asString() == ignoredDependency:
      continue
    var found = false
    for candidate in item.dependencies:
      if candidate.manifest.getIdentity() == dependency:
        found = true
        break
    if not found:
      result.add dependency

proc getMissingDependencyIdentities(T: typedesc[PackDependencyManager], source: PackSource, manifest: PackManifest): seq[PackIdVersion] {.impl: "packdependencymanager_getMissingDependencyIdentitiesV2".} =
  let dependencies = manifest.getDependentPackIdentities()

  for dependency in dependencies:
    if dependency.id.asString() == ignoredDependency:
      continue
    var found = false
    let wanted = dependency
    let visit = proc (candidate: PackManifest) {.closure, raises: [].} =
      if candidate.getIdentity() == wanted:
        found = true
    source.forEachPackManifestConst(visit)
    if not found:
      result.add dependency

proc packIsDependedUpon(T: typedesc[PackDependencyManager], a0: PackManifest, a1: PackManifest): bool {.impl: "packdependencymanager_packIsDependedUpon".} =
  let dependencies = a1.getDependentPackIdentities()
  for dependency in dependencies:
    if a0.getIdentity() == dependency:
      return true
  false

proc hasMissingDependencies(T: typedesc[PackDependencyManager], item: PackContentItem): bool {.impl: "packdependencymanager_hasMissingDependencies".} =
  if PackDependencyManager.getMissingDependencyIdentities(item).len != 0:
    return true
  item.manifest.hasLegacyModuleDependencies()

proc hasMissingDependencies(T: typedesc[PackDependencyManager], source: PackSource, manifest: PackManifest): bool {.impl: "packdependencymanager_hasMissingDependenciesV2".} =
  if PackDependencyManager.getMissingDependencyIdentities(source, manifest).len != 0:
    return true
  manifest.hasLegacyModuleDependencies()
