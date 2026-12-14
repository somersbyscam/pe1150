import api
import core/resource/coreresourceutil
import game/components/componentstypes
import core/util/jsontext

proc modelFor(manifest: PackManifest, report: PackReport, copyReport: bool): PackModel =
  construct(result, manifest)
  if report != nil:
    if copyReport:
      result.report[] = report[]
    result.unk64 = report.hasWarnings()

proc parseIds(text: string): seq[PackIdVersion] =
  var root = jsonNull()
  if jsonParse(text, root, true) and root.isArray:
    for entry in root:
      var identity: PackIdVersion
      construct(identity)
      if ResourceHelper.deserializePackStackEntry(entry, identity, PackManifestFactory.MANIFEST_PACK_UUID_UPGRADE_SALT):
        result.add identity

proc fillModels(source: PackSource, text: string, selected: var seq[PackModel], others: var seq[PackModel], report: PackSourceReport) =
  let selectedRef = addr selected
  let othersRef = addr others
  var parsed = jsonNull()
  if jsonParse(text, parsed, true) and parsed.isArray:

    for identity in parseIds(text):
      let wanted = identity
      source.forEachPackManifest(proc (manifest: PackManifest) {.closure, raises: [].} =
        if wanted == manifest.getIdentity():
          selectedRef[].add modelFor(manifest, report.getReport(manifest.getIdentity()), true))
  source.forEachPackManifest(proc (manifest: PackManifest) {.closure, raises: [].} =
    if manifest.isHidden():
      return
    var present = false
    for model in selectedRef[]:
      if manifest.getIdentity() == model.manifest.getIdentity():
        present = true
        break
    if not present:
      othersRef[].add modelFor(manifest, report.getReport(manifest.getIdentity()), true))

proc loadPacks(T: typedesc[PacksModelFactory], stream: pointer, source: PackSource, a2: var seq[PackModel], a3: var seq[PackModel], factory: var PackManifestFactory, entitlements: ptr EntitlementManager) {.impl: "packsmodelfactory_loadPacks".} =
  let report = source.load(factory, entitlements)
  a2.setLen(0)
  a3.setLen(0)
  let text = readTextStream(stream)
  fillModels(source, text, a2, a3, report)

proc loadPacks(T: typedesc[PacksModelFactory], source: PackSource, models: var seq[PackModel], factory: var PackManifestFactory, entitlements: ptr EntitlementManager) {.impl: "packsmodelfactory_loadPacksV2".} =
  let report = source.load(factory, entitlements)
  let modelsRef = addr models
  source.forEachPackManifest(proc (manifest: PackManifest) {.closure, raises: [].} =
    modelsRef[].add modelFor(manifest, report.getReport(manifest.getIdentity()), false))

proc deserializeFile(T: typedesc[PacksModelFactory], stream: pointer): seq[PackIdVersion] {.impl: "packsmodelfactory_deserializeFile".} =
  parseIds(readTextStream(stream))
