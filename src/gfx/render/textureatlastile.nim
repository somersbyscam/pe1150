import api

proc construct(self: var TextureAtlasTile, a0: Color, a1: bool, location: ResourceLocation) {.impl: "textureatlastile_construct".} =
  self.location = location
  self.unkc = a0
  self.uvs = @[]
  self.textureData = nil
  self.unk2c = a1
  self.unk30 = 0
  self.unk34 = Color.NIL
  self.unk44 = Color.WHITE

proc construct(self: var TextureAtlasTile, other: var TextureAtlasTile) {.impl: "textureatlastile_constructV2".} =
  self.location = other.location
  self.unkc = other.unkc
  self.uvs = move(other.uvs)
  self.textureData = other.textureData
  self.unk2c = other.unk2c
  self.unk30 = other.unk30
  self.unk34 = other.unk34
  self.unk44 = other.unk44

proc assign(self: var TextureAtlasTile, other: var TextureAtlasTile) {.impl: "textureatlastile_assign".} =
  if addr(self) == addr(other):
    return
  self.unkc = other.unkc
  self.unk2c = other.unk2c
  self.unk44 = other.unk44
  self.location = other.location
  self.unk30 = other.unk30
  self.unk34 = other.unk34
  self.uvs = other.uvs
  self.textureData = other.textureData

proc loadTexture(self: var TextureAtlasTile, textureGroup: MceTextureGroup) {.impl: "textureatlastile_loadTexture".} =
  let pair = textureGroup.getTexturePair(self.location)
  self.textureData = addr pair.textureData
  if not self.textureData[].isValid():
    discard ImageUtils.uncompress(self.textureData[], false)

proc getActualWidth(self: TextureAtlasTile): uint32 {.impl: "textureatlastile_getActualWidth".} =
  result = self.textureData[].getTextureDescription().width shr (uint32(self.unk2c) and 0x1f)
  if result < TextureAtlas.MIN_TILE_SIDE:
    result = TextureAtlas.MIN_TILE_SIDE

proc getActualHeight(self: TextureAtlasTile): uint32 {.impl: "textureatlastile_getActualHeight".} =
  result = self.textureData[].getTextureDescription().height shr (uint32(self.unk2c) and 0x1f)
  if result < TextureAtlas.MIN_TILE_SIDE:
    result = TextureAtlas.MIN_TILE_SIDE

proc getWidth(self: TextureAtlasTile): uint32 {.impl: "textureatlastile_getWidth".} =
  result = self.textureData[].getTextureDescription().width
  if result < TextureAtlas.MIN_TILE_SIDE:
    result = TextureAtlas.MIN_TILE_SIDE

proc getHeight(self: TextureAtlasTile): uint32 {.impl: "textureatlastile_getHeight".} =
  result = self.textureData[].getTextureDescription().height
  if result < TextureAtlas.MIN_TILE_SIDE:
    result = TextureAtlas.MIN_TILE_SIDE

proc getArea(self: TextureAtlasTile): uint32 {.impl: "textureatlastile_getArea".} =
  var width = self.textureData[].getTextureDescription().width
  if width < TextureAtlas.MIN_TILE_SIDE:
    width = TextureAtlas.MIN_TILE_SIDE
  var height = self.textureData[].getTextureDescription().height
  if height < TextureAtlas.MIN_TILE_SIDE:
    height = TextureAtlas.MIN_TILE_SIDE
  height * width
