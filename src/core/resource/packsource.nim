import api
import game/components/componentstypes
import core/util/jsontext

proc getPackOrigin(self: PackSource): PackOrigin {.impl: "packsource_getPackOrigin".} =
  PackOrigin(0)

proc destruct(self: PackSource) {.impl: "packsource_destruct".} =
  discard

proc resolveUpgradeDependencies(self: PackSource, report: PackSourceReport) {.impl: "packsource_resolveUpgradeDependencies".} =
  let formatVersion = PackManifestFactory.CURRENT_MANIFEST_VERSION

  for key, _ in report.reports.pairs:
    let identity = key
    var found: PackManifest = nil
    self.forEachPackManifest(proc (manifest: PackManifest) {.closure, raises: [].} =
      if found == nil and manifest.getIdentity() == identity:
        found = manifest)
    if found == nil or not found.hasLegacyModuleDependencies():
      continue
    let legacy = found.getLegacyModuleDependencies()
    var upgraded: seq[PackIdVersion]
    for dependency in legacy:
      let wanted = dependency.getUpgradedPackId()
      self.forEachPackManifestConst(proc (manifest: PackManifest) {.closure, raises: [].} =
        if manifest.hasModule(wanted):
          upgraded.add manifest.getIdentity())
    if legacy.len == upgraded.len:
      found.clearLegacyModuleDependencies()
      for dependency in upgraded:
        found.addPackDependency(dependency)
      var json = jsonNull()
      found.serialize(formatVersion, json)
      let text = jsonWriteStyled(json)
      let writeReport = newPackReport()
      let strategy = PackAccessStrategy.createForResourceLocation(found.getLocation(), writeReport)
      if strategy != nil and not writeReport.hasErrors():
        discard strategy.writeAsset(PackManifestFactory.MANIFEST_PATH, text)

proc fetchPack(self: PackSource, identity: PackIdVersion): PackManifest {.impl: "packsource_fetchPack".} =
  var found: PackManifest = nil
  let visit = proc (manifest: PackManifest) {.closure, raises: [].} =
    if found == nil and manifest.getIdentity() == identity:
      found = manifest
  self.forEachPackManifest(visit)
  found
