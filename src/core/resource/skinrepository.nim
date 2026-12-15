import api
import game/components/componentstypes
import game/commands/commandstypes
import core/resource/skinrepositorydata
from std/strutils import splitLines
from std/sets import initHashSet, incl, contains

proc construct(self: SkinRepository, options: Options, geometryGroup: SkinGeometryGroup, textureGroup: MceTextureGroup, customSkinLocation: ResourceLocation, factory: var PackManifestFactory, entitlements: var EntitlementManager, storeCatalog: var StoreCatalogRepository, a7: uint64) {.impl: "skinrepository_construct".} =
  self.unk4 = nil
  self.options = options
  self.textureGroup = textureGroup
  self.seed = a7
  self.geometryGroup = geometryGroup
  self.unk1c = addr factory
  self.storeCatalogRepository = addr storeCatalog
  self.entitlementManager = addr entitlements
  self.skinPacksByType = initHashMap[int32, seq[Unowned[SkinPack]]](10)
  self.selectedSkin = nil
  self.customSkinLocation = customSkinLocation
  self.pickingImage = false
  self.pickCallback = nil
  discard self.skinPacksByType.mgetOrPut(0, @[])
  discard self.skinPacksByType.mgetOrPut(1, @[])
  var models: seq[ResourceLocation]
  for path in builtinModelPackFiles:
    models.add ResourceLocation(path: path, fileSystem: ResourceFileSystem(1), unk8: "")
  self.geometryGroup.loadModelPackFiles(models)
  var standard: seq[Skin]
  standard.add initSkin("Steve", "skin.name.steve", "geometry.humanoid.custom",
    ResourceLocation(path: "resource_packs/skins/skinpacks/Base/steve.png", fileSystem: ResourceFileSystem(1), unk8: ""),
    SkinSkinType(1), 1'f32, "")
  standard.add initSkin("Alex", "skin.name.alex", "geometry.humanoid.customSlim",
    ResourceLocation(path: "resource_packs/skins/skinpacks/Base/alex.png", fileSystem: ResourceFileSystem(1), unk8: ""),
    SkinSkinType(1), 1'f32, "")
  standard.add initSkin("Custom", "skins.custom", "geometry.humanoid.custom",
    self.customSkinLocation, SkinSkinType(0), 1'f32, "")
  standard.add initSkin("CustomSlim", "skins.customSlim", "geometry.humanoid.customSlim",
    self.customSkinLocation, SkinSkinType(0), 1'f32, "")
  standard.add initSkin("Dummy", "skin.name.dummy", "geometry.humanoid.custom",
    ResourceLocation(path: "resource_packs/skins/skinpacks/Base/dummy.png", fileSystem: ResourceFileSystem(1), unk8: ""),
    SkinSkinType(0), 1'f32, "")
  let standardPack = newSkinPack(SkinPackSkinPackType(0), "Standard",
    "skins.skinpackHeader.standard", standard, false)
  self.ownedSkinPacks.add standardPack
  self.skinPacksByType.mgetOrPut(0, @[]).add unowned(standardPack)
  var textures = initHashSet[string]()
  var index = ""
  if Resource.load(ResourceLocation(path: "skintextures.txt", fileSystem: ResourceFileSystem(1)), index):
    for path in index.splitLines():
      textures.incl path
  for entry in builtinPremiumSkinPacks:
    let id = MceUUID.fromString(entry.uuid)
    var skins, remoteOnly: seq[Skin]
    for s in entry.skins:
      let skin = initSkin(s.serializable, s.name, s.geometry, s.path, SkinSkinType(s.skinType),
        s.guiScale, s.cape)
      if s.path in textures: skins.add skin
      else: remoteOnly.add skin
    # peers supply their own pixels for these ids
    if remoteOnly.len > 0:
      self.ownedSkinPacks.add newSkinPack(SkinPackSkinPackType(1),
        entry.serializableName, entry.name, id, remoteOnly, entry.hiddenIfUnowned)
    if skins.len == 0:
      continue
    let premiumPack = newSkinPack(SkinPackSkinPackType(1),
      entry.serializableName, entry.name, id, skins, entry.hiddenIfUnowned)
    self.ownedSkinPacks.add premiumPack
    self.skinPacksByType.mgetOrPut(1, @[]).add unowned(premiumPack)
  self.generatePreviewEntitlements()
  self.generatePremiumSkinPacks()
  self.importSkinPacks()
  self.generateAllSkinPacks()
  self.selectedSkin = self.getDefaultSkin(SkinRepositoryDefaultSkin.Alex)
  self.lastCustomSkin = self.getDefaultSkin(SkinRepositoryDefaultSkin.Dummy)
  if self.options.getSkinId().len != 0:
    var skin = self.getSkinConst(self.options.getSkinId())
    if skin == nil:
      skin = self.getDefaultSkin(SkinRepositoryDefaultSkin.Alex)
    self.selectedSkin = skin
    if skin[].isCustomSkin():
      if not self.isValidSkin(self.customSkinLocation):
        self.setDefaultSkin()
    self.options.setSkinId(self.selectedSkin[].getSerializable())
    Options.save()
  else:
    self.setDefaultSkin()
  if self.options.getLastCustomSkinId().len != 0:
    var skin = self.getSkinConst(self.options.getLastCustomSkinId())
    if skin == nil:
      skin = self.getDefaultSkin(SkinRepositoryDefaultSkin.Alex)
    if skin[].isCustomSkin():
      self.lastCustomSkin = skin
      self.options.setLastCustomSkinId(skin[].getSerializable())
      Options.save()
  for id in self.options.getRecentSkinIds():
    if id.len != 0:
      var skin = self.getSkinConst(id)
      if skin == nil:
        skin = self.getDefaultSkin(SkinRepositoryDefaultSkin.Alex)
      discard self.addRecentSkin(skin)

proc generatePreviewEntitlements(self: SkinRepository) {.impl: "skinrepository_generatePreviewEntitlements".} =
  discard

proc generatePremiumSkinPacks(self: SkinRepository) {.impl: "skinrepository_generatePremiumSkinPacks".} =
  let self {.cursor.} = self
  let source = newInPackagePackSource(PackType(5))
  discard source.load(self.unk1c[], self.entitlementManager)
  let visit = proc (manifest: PackManifest) {.closure, raises: [].} =
    discard self.loadPremiumSkinPack(manifest)
  source.forEachPackManifest(visit)

proc importSkinPacks(self: SkinRepository) {.impl: "skinrepository_importSkinPacks".} =
  let self {.cursor.} = self
  var keys: HashMap[string, string]
  let source = newDirectoryPackSource(self.getSkinPacksPath(), PackType(5), PackOrigin(3), keys)
  discard source.load(self.unk1c[], self.entitlementManager)
  source.forEachPackManifest(proc (manifest: PackManifest) {.closure, raises: [].} =
    discard self.loadPremiumSkinPack(manifest))

proc generateAllSkinPacks(self: SkinRepository) {.impl: "skinrepository_generateAllSkinPacks".} =
  self.skinPacks.setLen(0)
  var node = self.skinPacksByType.firstNode()
  while node != 0:
    for pack in self.skinPacksByType.nodeVal(node):
      self.skinPacks.add pack
    node = self.skinPacksByType.nextNode(node)

proc getDefaultSkin(self: SkinRepository, defaultSkin: SkinRepositoryDefaultSkin): ptr Skin {.impl: "skinrepository_getDefaultSkin".} =
  result = self.getSkinConst(self.getSkinId(defaultSkin))
  if result == nil:
    result = self.getDefaultSkin(SkinRepositoryDefaultSkin.Alex)

proc setDefaultSkin(self: SkinRepository) {.impl: "skinrepository_setDefaultSkin".} =
  var random: Random
  let seed = uint32(self.seed and 0xffffffff'u64)
  random.seed = seed
  random.haveNextNextGaussian = false
  random.nextNextGaussian = 0'f32
  random.mt[0] = seed
  var previous = seed
  for i in 1 ..< 398:
    let mixed = (previous xor (previous shr 30)) * 0x6c078965'u32
    random.mt[i] = mixed + uint32(i)
    previous = random.mt[i]
  random.mti = 0x270
  random.initedIdx = 0x18e
  let pick = (genrand_int32(random) and 1'u32) xor 3'u32
  self.selectedSkin = self.getDefaultSkin(SkinRepositoryDefaultSkin(int(pick)))
  if self.selectedSkin[].isCustomSkin():
    if not self.isValidSkin(self.customSkinLocation):
      self.setDefaultSkin()
  self.options.setSkinId(self.selectedSkin[].getSerializable())
  Options.save()

proc getSkin(self: SkinRepository, id: string): ptr Skin {.impl: "skinrepository_getSkin".} =
  result = self.getSkinConst(id)
  if result == nil:
    let separator = id.find('_')
    if separator > 0:
      let packId = id[0 ..< separator]
      for pack in self.ownedSkinPacks:
        if pack.getSerializableName() == packId:
          for i in 0 ..< pack.skins.len:
            if pack.skins[i].getSerializable() == id:
              return addr pack.skins[i]
    result = self.getDefaultSkin(SkinRepositoryDefaultSkin.Alex)

proc setSkin(self: SkinRepository, skin: ptr Skin, save: bool) {.impl: "skinrepository_setSkin".} =
  self.selectedSkin = skin
  if skin[].isCustomSkin():
    if not self.isValidSkin(self.customSkinLocation):
      self.setDefaultSkin()
  if save:
    self.doNameSwap()
  self.options.setSkinId(self.selectedSkin[].getSerializable())
  Options.save()

proc setLastCustomSkin(self: SkinRepository, skin: ptr Skin) {.impl: "skinrepository_setLastCustomSkin".} =
  self.lastCustomSkin = skin
  self.options.setLastCustomSkinId(skin[].getSerializable())
  Options.save()

proc addRecentSkin(self: SkinRepository, skin: ptr Skin): bool {.impl: "skinrepository_addRecentSkin".} =
  if skin == nil:
    return false
  if int32(skin[].getSkinPack().getSkinPackType()) != 1:
    return false
  for known in self.recentSkins:
    if known == skin:
      return false
  self.recentSkins.add skin
  if self.recentSkins.len > 3:
    self.recentSkins.delete(0)
  true

proc setEntitlementOnSkinPack(self: SkinRepository, pack: SkinPack) {.impl: "skinrepository_setEntitlementOnSkinPack".} =
  discard

proc refreshEntitlementsOnSkinPacks(self: SkinRepository) {.impl: "skinrepository_refreshEntitlementsOnSkinPacks".} =
  discard

proc destruct(self: SkinRepository) {.impl: "skinrepository_destruct".} =
  discard

proc getSkinPackByName(self: SkinRepository, name: string): SkinPack {.impl: "skinrepository_getSkinPackByName".} =
  for pack in self.skinPacks:
    if pack.getName() == name:
      return pack
  nil

proc getSkinConst(self: SkinRepository, id: string): ptr Skin {.impl: "skinrepository_getSkinConst".} =
  var parts: seq[string]
  Util.splitString(id, '_', parts)
  if parts.len == 2:
    for pack in self.skinPacks:
      if pack.getSerializableName() == parts[0]:
        for i in 0 ..< pack.skins.len:
          if pack.skins[i].getSerializable() == id:
            return addr pack.skins[i]
  nil

proc hasDefaultSkin(self: SkinRepository, defaultSkin: SkinRepositoryDefaultSkin): bool {.impl: "skinrepository_hasDefaultSkin".} =
  self.getSkinConst(self.getSkinId(defaultSkin)) != nil

proc getSkinId(self: SkinRepository, defaultSkin: SkinRepositoryDefaultSkin): string {.impl: "skinrepository_getSkinId".} =
  case defaultSkin
  of SkinRepositoryDefaultSkin.Custom: "Standard_Custom"
  of SkinRepositoryDefaultSkin.CustomSlim: "Standard_CustomSlim"
  of SkinRepositoryDefaultSkin.Alex: "Standard_Alex"
  of SkinRepositoryDefaultSkin.Steve: "Standard_Steve"
  of SkinRepositoryDefaultSkin.Dummy: "Standard_Dummy"

proc hasValidCustomSkin(self: SkinRepository): bool {.impl: "skinrepository_hasValidCustomSkin".} =
  self.isValidSkin(self.customSkinLocation)

proc doNameSwap(self: SkinRepository) {.impl: "skinrepository_doNameSwap".} =
  let username = self.options.getUsername()
  let alex = self.getDefaultSkin(SkinRepositoryDefaultSkin.Alex)
  let steve = self.getDefaultSkin(SkinRepositoryDefaultSkin.Steve)
  if self.selectedSkin != alex and self.selectedSkin != steve:
    return
  var swap = username == I18n.get(alex[].getName())
  if not swap:
    swap = username == I18n.get(steve[].getName())
  if swap:
    self.options.setUsername(I18n.get(self.selectedSkin[].getName()))

proc getSelectedSkin(self: SkinRepository, checkPremiumLocked: bool): ptr Skin {.impl: "skinrepository_getSelectedSkin".} =
  if checkPremiumLocked and self.selectedSkin[].premiumLocked():
    self.selectedSkin = self.getDefaultSkin(SkinRepositoryDefaultSkin.Alex)
    if self.selectedSkin[].isCustomSkin():
      if not self.isValidSkin(self.customSkinLocation):
        self.setDefaultSkin()
    self.options.setSkinId(self.selectedSkin[].getSerializable())
    Options.save()
  self.selectedSkin

proc getLastCustomSkinId(self: SkinRepository): ptr Skin {.impl: "skinrepository_getLastCustomSkinId".} =
  self.lastCustomSkin

proc getCustomSkinLocation(self: SkinRepository): ResourceLocation {.impl: "skinrepository_getCustomSkinLocation".} =
  self.customSkinLocation

proc isValidSkin(self: SkinRepository, location: ResourceLocation): bool {.impl: "skinrepository_isValidSkin".} =
  var texture = Resource.loadTexture(location)
  let description = texture.getTextureDescription()
  if description.width != 0x40:
    return false
  description.height == 0x40 or description.height == 0x20

proc storeCustomSkin(self: SkinRepository, location: ResourceLocation): bool {.impl: "skinrepository_storeCustomSkin".} =
  if not self.isValidSkin(location):
    return false

  discard fstreamCopyFile(location.getFullPath(), self.customSkinLocation.getFullPath())
  true

proc pickCustomSkin(self: SkinRepository, callback: proc (a0: SkinRepositoryPickCustomSkinResult) {.closure, raises: [].}) {.impl: "skinrepository_pickCustomSkin".} =
  if self.pickingImage:
    return
  self.pickingImage = true
  self.pickCallback = callback
  AppPlatform.singleton().pickImage(self)

proc saveRecentSkins(self: SkinRepository) {.impl: "skinrepository_saveRecentSkins".} =
  var ids: seq[string]
  for skin in self.recentSkins:
    ids.add skin[].getSerializable()
  self.options.setRecentSkinIds(ids)
  Options.save()

proc getNumRecentSkins(self: SkinRepository): int32 {.impl: "skinrepository_getNumRecentSkins".} =
  int32(self.recentSkins.len)

proc getRecentSkins(self: SkinRepository): seq[ptr Skin] {.impl: "skinrepository_getRecentSkins".} =
  self.recentSkins

proc getSkinPacksByType(self: SkinRepository, packType: SkinPackSkinPackType): seq[SkinPack] {.impl: "skinrepository_getSkinPacksByType".} =
  for pack in self.skinPacksByType.getOrDefault(int32(packType)):
    result.add pack

proc getSkinPacksPath(self: SkinRepository): string {.impl: "skinrepository_getSkinPacksPath".} =
  AppPlatform.singleton().getUserdataPathForLevels() & SkinRepository.SKIN_PACKS_PATH

proc loadPremiumSkinPack(self: SkinRepository, manifest: PackManifest): bool {.impl: "skinrepository_loadPremiumSkinPack".} =
  let report = newPackReport()
  let access = PackAccessStrategy.createForResourceLocation(manifest.getLocation(), report)
  if report.hasErrors():
    return false
  access.generateAssetSet()
  var text = ""
  if not access.getAsset("skins.json", text):
    return false
  var root: JsonValue
  if not parseJsonText(text, root):
    return false
  I18n.appendLanguageStrings(access)
  let serializeName = root["serialize_name"].asString("")
  let localizationName = root["localization_name"].asString("")

  var skins: seq[Skin]
  for entry in root["skins"].items:
    let skinName = entry["localization_name"].asString("")
    var geometry = entry["geometry"].asString("")
    if geometry != SkinRepository.GEOMETRY_CUSTOM and geometry != SkinRepository.GEOMETRY_CUSTOM_SLIM:
      geometry = SkinRepository.GEOMETRY_CUSTOM
    let texture = entry["texture"].asString("")
    let free = entry["type"].asString("") == "free"
    let packLocation = manifest.getLocation()
    let location = ResourceLocation(path: texture, fileSystem: packLocation.fileSystem,
      unk8: packLocation.unk8)
    var data = ""
    if not access.getAsset(texture, data) or data.len == 0:
      continue
    if self.textureGroup.loadTexture(location, data, false) == nil:
      continue
    skins.add initSkin(serializeName & skinName, "skin." & serializeName & "." & skinName,
      geometry, location, SkinSkinType(if free: 1 else: 2), 1'f32, "")
  if skins.len == 0:
    return false
  let pack = newSkinPack(SkinPackSkinPackType(1), serializeName, "skinpack." & localizationName,
    manifest.getIdentity().id, skins, false)
  self.ownedSkinPacks.add pack
  self.skinPacksByType.mgetOrPut(1, @[]).insert(unowned(pack), 0)

  self.generateAllSkinPacks()
  true

proc importSkinPack(self: SkinRepository, manifest: PackManifest, a1: bool): bool {.impl: "skinrepository_importSkinPack".} =
  true

proc hasFinishedLoading(self: SkinRepository): bool {.impl: "skinrepository_hasFinishedLoading".} =
  self.geometryGroup.hasFinishedLoading()

proc refreshPremiumSkinPacks(self: SkinRepository) {.impl: "skinrepository_refreshPremiumSkinPacks".} =
  self.generatePreviewEntitlements()
  self.refreshEntitlementsOnSkinPacks()
  let source = newInPackagePackSource(PackType(5))
  discard source.load(self.unk1c[], self.entitlementManager)
  let visit = proc (manifest: PackManifest) {.closure, raises: [].} =
    let report = newPackReport()
    let access = PackAccessStrategy.createForResourceLocation(manifest.getLocation(), report)
    if not report.hasErrors():
      access.generateAssetSet()
      I18n.appendLanguageStrings(access)
  source.forEachPackManifest(visit)

proc getSkinPackDirectory(self: SkinRepository): string {.impl: "skinrepository_getSkinPackDirectory".} =
  AppPlatform.singleton().getUserdataPathForLevels() & SkinRepository.SKIN_PACKS_PATH

proc onImagePickingSuccess(self: SkinRepository, path: string) {.impl: "skinrepository_onImagePickingSuccess".} =
  self.pickingImage = false
  let location = ResourceLocation(path: path, fileSystem: ResourceFileSystem(2), unk8: "")
  if not self.storeCustomSkin(location):
    self.pickCallback(SkinRepositoryPickCustomSkinResult(1))
  elif self.textureGroup.loadTexture(self.customSkinLocation, true) == nil:
    self.pickCallback(SkinRepositoryPickCustomSkinResult(1))
  else:
    self.pickCallback(SkinRepositoryPickCustomSkinResult(0))

proc onImagePickingCanceled(self: SkinRepository) {.impl: "skinrepository_onImagePickingCanceled".} =
  self.pickingImage = false
  self.pickCallback(SkinRepositoryPickCustomSkinResult(2))
