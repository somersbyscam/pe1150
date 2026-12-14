import api

proc construct(self: NinePatchLayer, description: NinePatchDescription, texture: MceTexturePtr, width: float32, height: float32) {.impl: "ninepatchlayer_construct".} =
  construct(GuiElement(self), true, true, 0, 0, 0x18, 0x18)
  self.layerWidth = -1.0
  self.layerHeight = -1.0
  self.description = description
  self.texture = newMceTexturePtr(texture)
  self.excluded = 0
  self.setSize(width, height)

proc setSize(self: NinePatchLayer, width: float32, height: float32) {.impl: "ninepatchlayer_setSize".} =
  if fne(self.layerWidth, width) or fne(height, self.layerHeight):
    self.layerWidth = width
    self.layerHeight = height
    for i in 0'i32 .. 8'i32:
      self.buildQuad(i)

proc buildQuad(self: NinePatchLayer, index: int32) {.impl: "ninepatchlayer_buildQuad".} =
  let row = index div 3
  let column = index mod 3
  let quad = addr self.quads[index]
  quad.u0 = self.description.u[column]
  quad.u1 = self.description.u[column + 1]
  quad.v0 = self.description.v[row]
  quad.v1 = self.description.v[row + 1]
  quad.z = 0.0'f32
  let left = self.description.unk20[0]
  let right = self.description.unk20[1]
  let top = self.description.unk20[2]
  let bottom = self.description.unk20[3]
  if column == 2:
    quad.x0 = self.layerWidth - right
    quad.x1 = self.layerWidth
  elif column == 1:
    quad.x0 = left
    quad.x1 = self.layerWidth - right
  elif column == 0:
    quad.x0 = 0.0'f32
    quad.x1 = left
  if row == 2:
    quad.y0 = self.layerHeight - bottom
    quad.y1 = self.layerHeight
  elif row == 1:
    quad.y0 = top
    quad.y1 = self.layerHeight - bottom
  elif row == 0:
    quad.y0 = 0.0'f32
    quad.y1 = top

proc draw(self: NinePatchLayer, tessellator: Tessellator, x: float32, y: float32) {.impl: "ninepatchlayer_draw".} =
  tessellator.begin(0x24'i32)
  tessellator.addOffset(x, y, 0.0'f32)
  var mask = 1'u32
  for i in 0 .. 8:
    if (cast[uint32](self.excluded) and mask) == 0:
      let q = self.quads[i]
      tessellator.vertexUV(q.x0, q.y1, q.z, q.u0, q.v1)
      tessellator.vertexUV(q.x1, q.y1, q.z, q.u1, q.v1)
      tessellator.vertexUV(q.x1, q.y0, q.z, q.u1, q.v0)
      tessellator.vertexUV(q.x0, q.y0, q.z, q.u0, q.v0)
    mask = mask * 2
  tessellator.addOffset(-x, -y, 0.0'f32)
  tessellator.draw(ScreenRenderer.mScreenMaterials[0], self.texture)

proc drawCachedQuad(self: NinePatchLayer, tessellator: Tessellator, quad: NinePatchLayerCachedQuad) {.impl: "ninepatchlayer_drawCachedQuad".} =
  tessellator.vertexUV(quad.x0, quad.y1, quad.z, quad.u0, quad.v1)
  tessellator.vertexUV(quad.x1, quad.y1, quad.z, quad.u1, quad.v1)
  tessellator.vertexUV(quad.x1, quad.y0, quad.z, quad.u1, quad.v0)
  tessellator.vertexUV(quad.x0, quad.y0, quad.z, quad.u0, quad.v0)

proc exclude(self: NinePatchLayer, index: int32) {.impl: "ninepatchlayer_exclude".} =
  self.excluded = self.excluded or (1'i32 shl (index and 0x1f))

proc setExcluded(self: NinePatchLayer, mask: int32) {.impl: "ninepatchlayer_setExcluded".} =
  self.excluded = mask

proc getPatchInfo(self: NinePatchLayer, column: int32, row: int32, x: var float32, y: var float32, width: var float32, height: var float32) {.impl: "ninepatchlayer_getPatchInfo".} =
  let left = self.description.unk20[0]
  let right = self.description.unk20[1]
  let top = self.description.unk20[2]
  let bottom = self.description.unk20[3]
  if column == 2:
    x = self.layerWidth - right
    y = self.layerWidth
  elif column == 1:
    x = left
    y = self.layerWidth - right
  elif column == 0:
    x = 0.0'f32
    y = left
  if row == 2:
    width = self.layerHeight - bottom
    height = self.layerHeight
  elif row == 1:
    width = top
    height = self.layerHeight - bottom
  elif row == 0:
    width = 0.0'f32
    height = top

proc destruct(self: NinePatchLayer) {.impl: "ninepatchlayer_destruct".} =
  self.texture.destruct()
  GuiElement_destruct(self)
