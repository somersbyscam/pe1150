import api
import gfxentitytypes
import ../models/gfxmodelstypes

proc renderWaterHole(self: EntityRenderer, entity: Entity, pos: Vec3, a2: Vec2, partialTicks: float32) {.impl: "entityrenderer_renderWaterHole".} =
  discard

proc construct(self: EntityRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, hasWaterHole: bool) {.impl: "entityrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.dispatcher = dispatcher
  self.waterHole = hasWaterHole
  self.unk54 = 0'f32
  let group = MceRenderMaterialGroup.switchable
  self.unk58 = newMceMaterialPtr(group, "entity_alphatest")
  self.unk64 = newMceMaterialPtr(group, "entity_alphatest_glint")
  self.unk70 = newMceTexturePtr(textures, EntityShaderManager.GLINT_TEXTURE_LOCATION, false)
  self.textureGroup = textures

proc getAtlasTexture(self: EntityRenderer): MceTexturePtr {.impl: "entityrenderer_getAtlasTexture".} =
  self.textureGroup.getTexture(ResourceLocation(path: "atlas.terrain"), false)

proc destruct(self: EntityRenderer) {.impl: "entityrenderer_destruct".} =
  destruct(self.unk70)
  destruct(self.unk64)
  destruct(self.unk58)
  BaseEntityRenderer_destruct(self)

proc renderTrading(self: EntityRenderer, entity: Entity, a1: float32, pos: Vec3, a3: float32) {.impl: "entityrenderer_renderTrading".} =
  if not entity.isTrading():
    return
  let item = Item.mEmerald
  let icon = item.getIcon(0, 0, false)
  let u0 = icon.u0
  let v0 = icon.v0
  let u1 = icon.u1
  let v1 = icon.v1
  let tessellator = Tessellator.instance
  tessellator.begin(4)
  tessellator.normal(Vec3(x: -Vec3.UNIT_Z.x, y: -Vec3.UNIT_Z.y, z: -Vec3.UNIT_Z.z))
  tessellator.vertexUV(0.5'f32, 1'f32, 0'f32, u0, v0)
  tessellator.vertexUV(0.5'f32, 0'f32, 0'f32, u0, v1)
  tessellator.vertexUV(-0.5'f32, 0'f32, 0'f32, u1, v1)
  tessellator.vertexUV(-0.5'f32, 1'f32, 0'f32, u1, v0)
  let texture = ItemRenderer.getGraphics(item)
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  let ty = pos.y - entity.heightOffset
  for i in 0 .. 3:
    m.m[12 + i] = pos.z * m.m[8 + i] + pos.x * m.m[i] + m.m[12 + i] + ty * m.m[4 + i]
  let up = entity.height - entity.heightOffset + 0.5'f32
  for i in 0 .. 3:
    m.m[12 + i] = up * m.m[4 + i] + m.m[12 + i]
  matScale(m[], 0.5'f32)
  discard entity.getPos()
  let offset = EntityRenderDispatcher.getOffset()
  let camera = EntityRenderDispatcher.getCameraPos()
  let toCamera = Vec3(x: -pos.x - offset.x + camera.x, y: -pos.y - offset.y + camera.y, z: -pos.z - offset.z + camera.z)
  let rotation = MceMathUtility.getRotationFromNegZToVector(toCamera)
  glmRotate(m[], -(rotation.y * Math.RADDEG), 0, 1, 0)
  self.setupShaderParameters(entity, Color.NIL, Color.WHITE, a1, false)
  if tessellator.forceTessellateIntercept():
    tessellator.triggerIntercept(self.unk58, texture)
  else:
    tessellator.draw(self.unk58, texture)
  tessellator.setOffset(Vec3.ZERO)
  destruct(mref)
proc renderEffects(self: EntityRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "entityrenderer_renderEffects".} =
  discard

proc renderDebug(self: EntityRenderer, entity: Entity, options: Options) {.impl: "entityrenderer_renderDebug".} =
  discard options.getDevRenderBoundingBoxes()

proc renderLeash(self: EntityRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "entityrenderer_renderLeash".} =
  discard

proc isFancy(self: EntityRenderer): bool {.impl: "entityrenderer_isFancy".} =
  self.dispatcher.getMinecraftGame().getOptions().getFancyGraphics()

proc renderText(self: EntityRenderer, entity: Entity, text: string, a2: float32, a3: float32) {.impl: "entityrenderer_renderText".} =
  if text.len == 0:
    return
  let camera = EntityRenderDispatcher.getInstance().getClientInstance().getCameraEntity()
  if camera == entity:
    return
  let sneaking = entity.isSneaking()
  var radius = 64'f32
  if sneaking:
    radius = 32'f32
  let distSq = entity.distanceToSqr(camera)
  if distSq >= radius * radius and distSq == distSq:
    return
  var pos = entity.getInterpolatedPosition(a2)
  pos.y = (((a3 + 0.7'f32) + entity.aabb.max.y) - entity.aabb.min.y - entity.heightOffset) + pos.y
  if sneaking:
    self.renderTextInternal(text, pos, Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 0.125'f32),
      addr self.depthTestedNameTagMat, addr self.depthTestedNameTextMat, BaseEntityRenderer.NAME_TAG_COLOR)
  else:
    self.renderText(text, pos, Color.WHITE)

proc hasWaterHole(self: EntityRenderer): bool {.impl: "entityrenderer_hasWaterHole".} =
  self.waterHole

proc getFont(self: EntityRenderer): Font {.impl: "entityrenderer_getFont".} =
  self.dispatcher.getFont()

proc getOffset(self: EntityRenderer): Vec3 {.impl: "entityrenderer_getOffset".} =
  EntityRenderDispatcher.getOffset()

proc isRealityFullVRMode(self: EntityRenderer): bool {.impl: "entityrenderer_isRealityFullVRMode".} =
  self.dispatcher.getClientInstance().isRealityFullVRMode()
