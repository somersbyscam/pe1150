import api

proc construct(self: var Skin, serializable: string, name: string, geometryName: string, location: ResourceLocation, skinType: SkinSkinType, guiScale: float32, capeName: string) {.impl: "skin_construct".} =
  self.skinPack = nil
  self.skinIndex = -1
  self.serializable = serializable
  self.name = name
  self.geometryName = geometryName
  self.capeName = capeName
  self.skinLocation = location
  self.skinType = skinType
  self.guiScale = guiScale

proc construct(self: var Skin, serializable: string, name: string, geometryName: string, path: string, skinType: SkinSkinType, guiScale: float32, capeName: string) {.impl: "skin_constructV2".} =
  self.skinPack = nil
  self.skinIndex = -1
  self.serializable = serializable
  self.name = name
  self.geometryName = geometryName
  self.capeName = capeName
  self.skinLocation.path = path
  self.skinLocation.fileSystem = ResourceFileSystem(1)
  self.skinLocation.unk8 = ""
  self.skinType = skinType
  self.guiScale = guiScale

proc getName(self: Skin): string {.impl: "skin_getName".} =
  self.name

proc getSerializable(self: Skin): string {.impl: "skin_getSerializable".} =
  self.serializable

proc getGeometryName(self: Skin): string {.impl: "skin_getGeometryName".} =
  self.geometryName

proc getCapeName(self: Skin): string {.impl: "skin_getCapeName".} =
  self.capeName

proc getSkinLocation(self: Skin): ResourceLocation {.impl: "skin_getSkinLocation".} =
  self.skinLocation

proc isCustomSkin(self: Skin): bool {.impl: "skin_isCustomSkin".} =
  int32(self.skinType) == 0

proc getSkinPack(self: Skin): SkinPack {.impl: "skin_getSkinPack".} =
  self.skinPack

proc getSkinIndex(self: Skin): int32 {.impl: "skin_getSkinIndex".} =
  self.skinIndex

proc setSkinPack(self: var Skin, pack: SkinPack) {.impl: "skin_setSkinPack".} =
  self.skinPack = pack
  self.serializable = pack.getSerializableName() & "_" & self.serializable

proc setSkinIndex(self: var Skin, index: int32) {.impl: "skin_setSkinIndex".} =
  self.skinIndex = index

proc premiumLocked(self: Skin): bool {.impl: "skin_premiumLocked".} =
  if int32(self.skinType) == 2: not self.skinPack.isPremiumUnlocked() else: false

proc isPremium(self: Skin): bool {.impl: "skin_isPremium".} =
  int32(self.skinType) == 2

proc getGuiScale(self: Skin): float32 {.impl: "skin_getGuiScale".} =
  self.guiScale

proc `==`(self: Skin, other: Skin): bool {.impl: "skin_operator".} =
  cast[pointer](unsafeAddr self) == cast[pointer](unsafeAddr other)

proc destruct(self: var Skin) {.impl: "skin_destruct".} =
  discard

proc construct(self: var Skin, other: Skin) {.impl: "skin_constructV3".} =
  self = other
