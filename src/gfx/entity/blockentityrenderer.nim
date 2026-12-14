import api

proc destruct(self: BlockEntityRenderer) {.impl: "blockentityrenderer_destruct".} =
  BaseEntityRenderer_destruct(self)

proc renderAlpha(self: BlockEntityRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "blockentityrenderer_renderAlpha".} =
  discard

proc renderText(self: BlockEntityRenderer, entity: BlockEntity, text: string, a2: float32, a3: float32) {.impl: "blockentityrenderer_renderText".} =
  if text.len == 0:
    return
  let aabb = entity.getAABB()
  let offset = self.getOffset()
  if not (entity.distanceToSqr(offset) >= 1024'f32):
    var pos: Vec3
    construct(pos, entity.getPosition())
    pos.x = pos.x + 0.5'f32
    pos.y = (a3 + 0.7'f32 + aabb.max.y - aabb.min.y) + pos.y
    pos.z = 0.5'f32 + pos.z
    self.renderText(text, pos, Color.WHITE)

proc renderModel(self: BlockEntityRenderer, model: Model, texture: MceTexturePtr, material: MceMaterialPtr, texture2: MceTexturePtr) {.impl: "blockentityrenderer_renderModel".} =
  let savedTexture = model.activeTexture
  var chosen = texture2
  if not chosen.toBool():
    chosen = texture
  model.activeTexture = addr chosen
  let savedMaterial = model.activeMaterial
  var override = material
  if override.material == nil:
    model.activeMaterial = savedMaterial
  else:
    model.activeMaterial = addr override
  model.render()
  model.activeMaterial = savedMaterial
  model.activeTexture = savedTexture

proc renderModel(self: BlockEntityRenderer, model: Model, texture: MceTexturePtr) {.impl: "blockentityrenderer_renderModelV2".} =
  let savedTexture = model.activeTexture
  var chosen = texture
  model.activeTexture = addr chosen
  model.render()
  model.activeTexture = savedTexture

proc getOffset(self: BlockEntityRenderer): Vec3 {.impl: "blockentityrenderer_getOffset".} =
  BlockEntityRenderDispatcher.getPlayerPosition()

proc getFont(self: BlockEntityRenderer): Font {.impl: "blockentityrenderer_getFont".} =
  nil

proc isRealityFullVRMode(self: BlockEntityRenderer): bool {.impl: "blockentityrenderer_isRealityFullVRMode".} =
  false
