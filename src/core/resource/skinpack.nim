import api

proc construct(self: SkinPack, packType: SkinPackSkinPackType, serializableName: string, name: string, skins: seq[Skin], a4: bool) {.impl: "skinpack_construct".} =
  self.skinPackType = packType
  self.serializableName = serializableName
  self.name = name
  self.entitlement = nil
  self.size = 0
  self.hiddenIfUnowned = false
  self.unk35 = a4
  self.init(skins)

proc init(self: SkinPack, skins: seq[Skin]) {.impl: "skinpack_init".} =
  for skin in skins:
    self.skins.add skin
    let size = McFile.getFileSize(skin.getSkinLocation().getFullPath())
    if size != -1:
      self.size += uint64(size)
  for i in 0 ..< self.skins.len:
    self.skins[i].setSkinPack(self)
    self.skins[i].setSkinIndex(int32(i))

proc construct(self: SkinPack, packType: SkinPackSkinPackType, serializableName: string, name: string, id: MceUUID, skins: seq[Skin], a5: bool) {.impl: "skinpack_constructV2".} =
  self.skinPackType = packType
  self.serializableName = serializableName
  self.name = name
  self.entitlement = nil
  self.id = id
  self.hiddenIfUnowned = a5
  self.unk35 = false
  self.init(skins)

proc setEntitlement(self: SkinPack, entitlement: var Entitlement) {.impl: "skinpack_setEntitlement".} =
  self.entitlement = addr entitlement

proc hasEntitlement(self: SkinPack): bool {.impl: "skinpack_hasEntitlement".} =
  true

proc getSkins(self: SkinPack): seq[Skin] {.impl: "skinpack_getSkins".} =
  self.skins

proc getSerializableName(self: SkinPack): string {.impl: "skinpack_getSerializableName".} =
  self.serializableName

proc getName(self: SkinPack): string {.impl: "skinpack_getName".} =
  self.name

proc getId(self: SkinPack): MceUUID {.impl: "skinpack_getId".} =
  self.id

proc getSize(self: SkinPack): uint64 {.impl: "skinpack_getSize".} =
  self.size

proc getSkinPackType(self: SkinPack): SkinPackSkinPackType {.impl: "skinpack_getSkinPackType".} =
  self.skinPackType

proc isPremium(self: SkinPack): bool {.impl: "skinpack_isPremium".} =
  int32(self.skinPackType) == 1

proc isPremiumUnlocked(self: SkinPack): bool {.impl: "skinpack_isPremiumUnlocked".} =
  int32(self.skinPackType) == 1

proc isHiddenIfUnowned(self: SkinPack): bool {.impl: "skinpack_isHiddenIfUnowned".} =
  self.hiddenIfUnowned

proc equals(self: SkinPack, other: SkinPack): bool {.impl: "skinpack_equals".} =
  cast[pointer](self) == cast[pointer](other)
