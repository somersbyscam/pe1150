import api

proc construct(self: var SkinPackModel) {.impl: "skinpackmodel_construct".} =
  self.pack = nil
  self.emptySkinModel = SkinModel()
  self.skinModels = @[]

proc setup(self: var SkinPackModel, pack: SkinPack, repository: SkinRepository, userManager: pointer) {.impl: "skinpackmodel_setup".} =
  self.pack = pack
  self.repository = repository
  if pack != nil:

    for i in 0 ..< pack.skins.len:
      self.skinModels.add SkinModel(skin: addr pack.skins[i], repository: repository, userManager: userManager)

proc update(self: var SkinPackModel): bool {.impl: "skinpackmodel_update".} =
  false

proc getKeyArtLocation(self: SkinPackModel): ResourceLocation {.impl: "skinpackmodel_getKeyArtLocation".} =
  ResourceLocation()

proc getName(self: SkinPackModel): string {.impl: "skinpackmodel_getName".} =
  if self.pack == nil:
    return ""
  self.pack.getName()

proc getSize(self: SkinPackModel): int32 {.impl: "skinpackmodel_getSize".} =
  if self.pack == nil:
    return 0
  cast[int32](uint32(self.pack.getSize() and 0xffffffff'u64))

proc getNumSkins(self: SkinPackModel): int32 {.impl: "skinpackmodel_getNumSkins".} =
  if self.pack == nil:
    return 0
  int32(self.pack.skins.len)

proc getOfferName(self: SkinPackModel): string {.impl: "skinpackmodel_getOfferName".} =
  if self.pack == nil:
    return ""
  self.pack.getName()

proc getSerializableName(self: SkinPackModel): string {.impl: "skinpackmodel_getSerializableName".} =
  if self.pack == nil:
    return ""
  self.pack.getSerializableName()

proc getSkinModel(self: var SkinPackModel, index: int32): var SkinModel {.impl: "skinpackmodel_getSkinModel".} =
  if index < 0 or self.pack == nil or self.skinModels.len <= index:
    return self.emptySkinModel
  self.skinModels[index]

proc isAvailableForPurchase(self: SkinPackModel): bool {.impl: "skinpackmodel_isAvailableForPurchase".} =
  false

proc isUnlocked(self: SkinPackModel): bool {.impl: "skinpackmodel_isUnlocked".} =
  self.pack != nil

proc isValid(self: SkinPackModel): bool {.impl: "skinpackmodel_isValid".} =
  self.pack != nil

proc getPackId(self: SkinPackModel): MceUUID {.impl: "skinpackmodel_getPackId".} =
  if self.pack == nil:
    return MceUUID()
  self.pack.getId()
