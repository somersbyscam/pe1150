import api

proc construct(self: var TextureAtlasItem, name: string, count: uint32) {.impl: "textureatlasitem_construct".} =
  self.name = name
  self.uvs = @[]
  self.parsedNodeIndex = 0
  if count != 0:
    self.uvs.setLen(int(count))
