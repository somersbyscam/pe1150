import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: ChalkboardRenderer, textures: MceTextureGroup, a1: Font, a2: GeometryGroup) {.impl: "chalkboardrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.font = a1
  self.textMaterial = newMceMaterialPtr(MceRenderMaterialGroup.common, "sign_text")
  var small = a2.getGeometry("geometry.chalkboard_small")
  self.models[0] = newChalkboardModel(small)
  destruct(small)
  var medium = a2.getGeometry("geometry.chalkboard_medium")
  self.models[1] = newChalkboardModel(medium)
  destruct(medium)
  var large = a2.getGeometry("geometry.chalkboard_large")
  self.models[2] = newChalkboardModel(large)
  destruct(large)
  self.textures[0] = newMceTexturePtr(textures, ResourceLocation(path: "textures/item/chalkboard/chalkboard_small"), false)
  self.textures[1] = newMceTexturePtr(textures, ResourceLocation(path: "textures/item/chalkboard/chalkboard_medium"), false)
  self.textures[2] = newMceTexturePtr(textures, ResourceLocation(path: "textures/item/chalkboard/chalkboard_large"), false)
  self.models[0].activeTexture = addr self.textures[0]
  self.models[1].activeTexture = addr self.textures[1]
  self.models[2].activeTexture = addr self.textures[2]

proc render(self: ChalkboardRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "chalkboardrenderer_render".} =
  let board = ChalkboardBlockEntity(entity)
  if not board.isBaseChalkboard():
    return
  let width = board.getWidth()
  let height = board.getHeight()
  let size = int32(board.getChalkboardSize())
  let onGround = board.isOnGround()
  var model: ChalkboardModel
  var shift = 0'f32
  if size == 2:
    model = self.models[2]
    model.showLegs(onGround)
  elif size == 1:
    model = self.models[1]
    model.showLegs(onGround)
    shift = 0.5'f32
  else:
    model = self.models[0]
    model.showLegs(onGround)
  let rotation = int32(board.getRotation(region))
  var mref = worldStack().push()
  matTranslate(mref.deref()[], pos.x + 0.5'f32, pos.y + 1.5'f32, 0.5'f32 + pos.z)
  var angle: float32
  if not onGround:
    angle = 0'f32
    if rotation == 1:
      angle = 90'f32
    elif rotation == 2:
      angle = 180'f32
    elif rotation == 3:
      angle = -90'f32
  else:
    let steps = int32(board.getRotation(region))
    angle = float32(steps *% 0x168) / (if size != 0: 4'f32 else: 16'f32)
  glmRotate(mref.deref()[], -angle, 0, 1, 0)
  EntityShaderManager(self).setupShaderParameters(region, entity.getPosition(), a4, Vec2.ONE)
  var inner = worldStack().push()
  if not onGround:
    let m = inner.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - m.m[8 + i] * 0.4375'f32
  block:
    let m = inner.deref()
    for i in 0 .. 3:
      m.m[12 + i] = shift * m.m[i] + m.m[12 + i]
  self.renderText(board, width div 16, height div 16)
  matScale(inner.deref()[], 0.06237500160932541'f32, -0.0625'f32, -0.0625'f32)
  Model(model).render()
  destruct(inner)
  destruct(mref)

proc getModel(self: ChalkboardRenderer, size: ChalkboardSize): ChalkboardModel {.impl: "chalkboardrenderer_getModel".} =
  if int32(size) == 2: self.models[2]
  elif int32(size) == 1: self.models[1]
  else: self.models[0]

proc renderText(self: ChalkboardRenderer, entity: ChalkboardBlockEntity, a1: int32, a2: int32) {.impl: "chalkboardrenderer_renderText".} =
  var mref = worldStack().push()
  glmRotate(mref.deref()[], 180'f32, 0, 1, 0)
  let offsetX = 0.5'f32 * float32(a1) + -0.1'f32
  let offsetY = float32(a2) * (if a2 == 1: -0.5'f32 else: 0.25'f32) + -0.075'f32
  matTranslate(mref.deref()[], offsetX, offsetY, -0.0625'f32)
  glmRotate(mref.deref()[], 180'f32, 0, 0, 1)
  matScale(mref.deref()[], 0.010416666977107525'f32)
  let font = self.font
  font.drawWordWrap(entity.getText(), 0'f32, 0'f32, (float32(a1) + -1'f32) * 95'f32 + 85'f32,
    Color.WHITE, 1'f32, false, false, false, addr self.textMaterial)
  destruct(mref)

proc getPixelWidth(self: ChalkboardRenderer, width: int32): float32 {.impl: "chalkboardrenderer_getPixelWidth".} =
  (float32(width) + -1'f32) * 95'f32 + 85'f32

proc destruct(self: ChalkboardRenderer) {.impl: "chalkboardrenderer_destruct".} =
  destruct(self.textures[2])
  destruct(self.textures[1])
  destruct(self.textures[0])
  ChalkboardModel_destruct(self.models[2])
  ChalkboardModel_destruct(self.models[1])
  ChalkboardModel_destruct(self.models[0])
  destruct(self.textMaterial)
  BlockEntityRenderer_destruct(self)
