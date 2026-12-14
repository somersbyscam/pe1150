import api

proc construct(self: DirectoryPackSource, path: string, packType: PackType, origin: PackOrigin, contentKeys: HashMap[string, string]) {.impl: "directorypacksource_construct".} =
  self.path = path
  self.packType = packType
  self.packOrigin = origin
  self.contentKeys = contentKeys

proc destruct(self: DirectoryPackSource) {.impl: "directorypacksource_destruct".} =
  discard

proc forEachPackManifestConst(self: DirectoryPackSource, callback: proc (a0: PackManifest) {.closure, raises: [].}) {.impl: "directorypacksource_forEachPackManifestConst".} =
  for manifest in self.packs:
    callback(manifest)

proc forEachPackManifest(self: DirectoryPackSource, callback: proc (a0: PackManifest) {.closure, raises: [].}) {.impl: "directorypacksource_forEachPackManifest".} =
  for manifest in self.packs:
    callback(manifest)

proc load(self: DirectoryPackSource, factory: var PackManifestFactory, entitlements: ptr EntitlementManager): PackSourceReport {.impl: "directorypacksource_load".} =
  let self {.cursor.} = self
  self.packs.setLen(0)
  var report: PackSourceReport

  let factoryRef = addr factory
  let reportRef = addr report
  let visit = proc (path: string, a1: pointer) {.closure, raises: [].} =
    var location: ResourceLocation
    location.path = path
    location.fileSystem = ResourceFileSystem(2)
    location.unk8 = ""
    let packReport = newPackReport()
    let manifest = factoryRef[].create(location, entitlements, packReport, self.contentKeys)
    let identity = manifest.getIdentity()
    manifest.setPackOrigin(self.packOrigin)
    var category = if int32(self.packOrigin) != 5: 3'i32 else: 2'i32
    if int32(self.packOrigin) == 1:
      category = 1
    manifest.setPackCategory(PackCategory(category))
    if int8(manifest.getPackType()) == int8(self.packType) or int8(manifest.getPackType()) == 0:
      if not packReport.hasErrors():
        self.packs.add manifest
      reportRef[].addReport(identity, packReport)
    else:
      for error in packReport.getErrors():
        discard error.getEventErrorMessage()
  discard McFile.forEachIn(self.path, false, visit)
  report

proc getPackOrigin(self: DirectoryPackSource): PackOrigin {.impl: "directorypacksource_getPackOrigin".} =
  self.packOrigin
