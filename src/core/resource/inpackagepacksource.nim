import api

proc construct(self: var InPackagePackSourcePackMetaData, path: string, a1: bool, category: PackCategory) {.impl: "inpackagepacksource_construct".} =
  self.path = path
  self.unk4 = a1
  self.category = category

proc construct(self: InPackagePackSource, packType: PackType) {.impl: "inpackagepacksource_constructV2".} =
  self.packType = packType

proc destruct(self: InPackagePackSource) {.impl: "inpackagepacksource_destruct".} =
  discard

proc meta(path: string, hidden: bool, category: int32): InPackagePackSourcePackMetaData =
  InPackagePackSourcePackMetaData(path: path, unk4: hidden, category: PackCategory(category))

proc builtInPacks(packType: PackType): seq[InPackagePackSourcePackMetaData] =
  case int8(packType)
  of 1:
    @[meta("resource_packs/vanilla/", false, 1),
      meta("resource_packs/vanilla_music/", true, 1), meta("resource_packs/skins/", true, 1)]
  of 2:
    @[meta("behavior_packs/vanilla/", true, 1)]
  of 5:
    @[meta("resource_packs/skins_premium/EverydayHeroes", false, 2),
      meta("resource_packs/skins_premium/Pastel", false, 2),
      meta("resource_packs/skins_premium/AdventurersDream", false, 2),
      meta("resource_packs/skins_premium/PiratesAndFishfolk", false, 2),
      meta("resource_packs/skins_premium/Teamup", false, 2),
      meta("resource_packs/skins_premium/WisteriaGrove", false, 2),
      meta("resource_packs/skins_premium/TorchwallKingdom", false, 2),
      meta("resource_packs/skins_premium/PetPack", false, 2),
      meta("resource_packs/skins_premium/CyberSpace", false, 2),
      meta("resource_packs/skins_premium/SummerFestival", false, 2),
      meta("resource_packs/skins_premium/EneijaSurvivors", false, 2),
      meta("resource_packs/skins_premium/Sports", false, 2),
      meta("resource_packs/skins_premium/KingsAndPaupers", false, 2)]
  else:
    @[]

proc load(self: InPackagePackSource, factory: var PackManifestFactory, entitlements: ptr EntitlementManager): PackSourceReport {.impl: "inpackagepacksource_load".} =
  for entry in builtInPacks(self.packType):
    var location: ResourceLocation
    location.path = entry.path
    location.fileSystem = ResourceFileSystem(1)
    location.unk8 = ""
    let packReport = newPackReport()
    var noKeys: HashMap[string, string]
    let manifest = factory.create(location, entitlements, packReport, noKeys)
    manifest.setPackOrigin(PackOrigin(1))
    manifest.setPackCategory(entry.category)
    if manifest != nil:
      let identity = manifest.getIdentity()
      manifest.setHidden(entry.unk4)
      if int8(manifest.getPackType()) == int8(self.packType):
        if not packReport.hasErrors():
          self.packs.add manifest
        result.addReport(identity, packReport)

proc forEachPackManifestConst(self: InPackagePackSource, callback: proc (a0: PackManifest) {.closure, raises: [].}) {.impl: "inpackagepacksource_forEachPackManifestConst".} =
  for manifest in self.packs:
    callback(manifest)

proc forEachPackManifest(self: InPackagePackSource, callback: proc (a0: PackManifest) {.closure, raises: [].}) {.impl: "inpackagepacksource_forEachPackManifest".} =
  for manifest in self.packs:
    callback(manifest)

proc getPackOrigin(self: InPackagePackSource): PackOrigin {.impl: "inpackagepacksource_getPackOrigin".} =
  PackOrigin(1)
