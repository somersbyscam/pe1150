import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: SignRenderer, textures: MceTextureGroup, a1: Font) {.impl: "signrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.font = a1
  self.model = newSignModel()
  self.textMaterial = newMceMaterialPtr(MceRenderMaterialGroup.common, "sign_text")
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/sign"), false)

proc render(self: SignRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "signrenderer_render".} =
  let fullBlock = region.getBlockAndData(entity.getPosition())
  let data = fullBlock.data
  let standing = Block.mBlocks[fullBlock.id.value] == Block.mSign
  var outer = worldStack().push()
  if standing:
    matTranslate(outer.deref()[], pos.x + 0.5'f32, pos.y + 0.4375'f32, 0.5'f32 + pos.z)
    glmRotate(outer.deref()[], float32(uint32(data) * 360'u32) * -0.0625'f32, 0, 1, 0)
    self.model.unk118.visible = true
  else:
    matTranslate(outer.deref()[], pos.x + 0.5'f32, pos.y + 0.5'f32, 0.5'f32 + pos.z)
    let turned = outer.deref()
    var angle = -90'f32
    if data != 4'u8:
      angle = if data == 2'u8: -180'f32 else: -0'f32
    if data == 5'u8:
      angle = 90'f32
    glmRotate(turned[], angle, 0, 1, 0)
    let lowered = outer.deref()
    for i in 0 .. 3:
      lowered.m[12 + i] = (lowered.m[8 + i] * -0.4375'f32 - lowered.m[4 + i] * 0.3125'f32) + lowered.m[12 + i]
    self.model.unk118.visible = false
  var inner = worldStack().push()
  matScale(inner.deref()[], 0.6666667'f32, -0.6666667'f32, -0.6666667'f32)
  var uvScale: Vec2
  if a7 == 0:
    uvScale = Vec2.ONE
  else:
    uvScale = Vec2(x: 4'f32, y: 2'f32)
  EntityShaderManager(self).setupShaderParameters(region, entity.getPosition(), a4, uvScale)
  BlockEntityRenderer(self).renderModel(Model(self.model), self.texture, material, texture)
  destruct(inner)
  self.renderText(entity, 0.6666667'f32)
  destruct(outer)

proc renderText(self: SignRenderer, entity: BlockEntity, a1: float32) {.impl: "signrenderer_renderText".} =
  var mref = worldStack().push()
  let moved = mref.deref()
  let up = 0.46'f32 * a1
  let forward = 0.07'f32 * a1
  for i in 0 .. 3:
    moved.m[12 + i] = up * moved.m[4 + i] + moved.m[12 + i] + forward * moved.m[8 + i]
  let size = a1 * 0.015625'f32
  matScale(mref.deref()[], size, -size, size)
  let sign = SignBlockEntity(entity)
  var y = -20'i32
  for line in 0'i32 ..< 4'i32:
    var text = sign.getMessage(line)
    if line == sign.getSelectedLine():
      text = "> " & text & " <"
    let width = self.font.getLineLength(text, 1'f32, false)
    self.font.drawCached(text, float32(-width) * 0.5'f32, float32(y), Color.BLACK, false, false, addr self.textMaterial, -1'i32, false)
    y += 10
  destruct(mref)

proc destruct(self: SignRenderer) {.impl: "signrenderer_destruct".} =
  destruct(self.texture)
  destruct(self.textMaterial)
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  BlockEntityRenderer_destruct(self)
