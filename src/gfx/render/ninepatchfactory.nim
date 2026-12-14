import api

proc construct(self: var NinePatchFactory, textureGroup: MceTextureGroup, location: ResourceLocation) {.impl: "ninepatchfactory_construct".} =
  self.textureGroup = textureGroup
  self.location = location
  self.width = 1
  self.height = 1
  let pair = textureGroup.getTexturePair(location)
  self.width = int32(pair.textureData.getTextureDescription().width)
  self.height = int32(pair.textureData.getTextureDescription().height)

proc buildLayer(self: NinePatchFactory, rect: IntRectangle, a1: int32, a2: int32, a3: float32, a4: float32): NinePatchLayer =
  let description = NinePatchDescription.createSymmetrical(self.width, self.height, rect, a1, a2)
  var texture = self.textureGroup.getTexture(self.location, false)
  result = newNinePatchLayer(description, texture, a3, a4)
  destruct(texture)

proc createSymmetrical(self: NinePatchFactory, rect: IntRectangle, a1: int32, a2: int32, a3: float32, a4: float32): NinePatchLayer {.impl: "ninepatchfactory_createSymmetrical".} =
  self.buildLayer(rect, a1, a2, a3, a4)

proc createUniqueSymmetrical(self: NinePatchFactory, rect: IntRectangle, a1: int32, a2: int32, a3: float32, a4: float32): NinePatchLayer {.impl: "ninepatchfactory_createUniqueSymmetrical".} =
  self.buildLayer(rect, a1, a2, a3, a4)
