import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: ArrowRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "arrowrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.listener = newAppPlatformListener()
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/arrows"), false)
  construct(self.mesh)
  self.unk54 = 1.2'f32

proc destruct(self: ArrowRenderer) {.impl: "arrowrenderer_destruct".} =
  destruct(self.mesh)
  destruct(self.texture)
  AppPlatformListener_destruct(self.listener)
  EntityRenderer_destruct(self)

proc onAppSuspended(self: ArrowRenderer) {.impl: "arrowrenderer_onAppSuspended".} =
  self.mesh.reset()

proc render(self: ArrowRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "arrowrenderer_render".} =
  if not self.mesh.isValid():
    self.tessellate(tessInstance())
    var built = tessInstance().`end`(nil, false)
    self.mesh.assign(built)
    destruct(built)
  var mref = worldStack().push()
  let matrix = mref.deref()
  translatePos(matrix[], pos.x, pos.y, pos.z)
  let offset = mref.deref()
  for i in 0 .. 3:
    offset.m[12 + i] = offset.m[4 + i] * 0.075'f32 + offset.m[12 + i]
  let rotation = entity.getInterpolatedRotation(partialTicks)
  glmRotate(mref.deref()[], rotation.y + -90'f32, 0, 1, 0)
  glmRotate(mref.deref()[], rotation.x, 0, 0, 1)
  let shake = float32(Arrow(entity).getShakeTime()) - partialTicks
  if 0'f32 < shake:
    let wave = mthTable(ftoi(3'f32 * shake * mthSinScale()))
    glmRotate(mref.deref()[], -(shake * wave), 0, 0, 1)
  glmRotate(mref.deref()[], 45'f32, 1, 0, 0)
  matScale(mref.deref()[], 0.05625'f32)
  let back = mref.deref()
  for i in 0 .. 3:
    back.m[12 + i] = back.m[12 + i] - back.m[i] * 5'f32
  entity.unke1 = true
  EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, false)
  if not BaseEntityRenderer(self).forceTessellateIntercept():
    self.mesh.render(EntityShaderManager(self).getTransparentEntityMaterial(), self.texture, 0'u32, 0'u32)
  else:
    self.tessellate(tessInstance())
    tessInstance().triggerIntercept(EntityShaderManager(self).getTransparentEntityMaterial(), self.texture)
  destruct(mref)

proc tessellate(self: ArrowRenderer, tessellator: Tessellator) {.impl: "arrowrenderer_tessellate".} =
  tessellator.begin(12'i32)
  tessellator.normal(Vec3.UNIT_X)
  tessellator.vertexUV(-7'f32, -2'f32, -2'f32, 0'f32, 0.15625'f32)
  tessellator.vertexUV(-7'f32, -2'f32, 2'f32, 0.15625'f32, 0.15625'f32)
  tessellator.vertexUV(-7'f32, 2'f32, 2'f32, 0.15625'f32, 0.3125'f32)
  tessellator.vertexUV(-7'f32, 2'f32, -2'f32, 0'f32, 0.3125'f32)
  tessellator.normal(Vec3.UNIT_Z)
  tessellator.vertexUV(-8'f32, -2'f32, 0'f32, 0'f32, 0'f32)
  tessellator.vertexUV(8'f32, -2'f32, 0'f32, 0.5'f32, 0'f32)
  tessellator.vertexUV(8'f32, 2'f32, 0'f32, 0.5'f32, 0.15625'f32)
  tessellator.vertexUV(-8'f32, 2'f32, 0'f32, 0'f32, 0.15625'f32)
  tessellator.normal(Vec3.UNIT_Y)
  tessellator.vertexUV(-8'f32, 0'f32, -2'f32, 0'f32, 0'f32)
  tessellator.vertexUV(8'f32, 0'f32, -2'f32, 0.5'f32, 0'f32)
  tessellator.vertexUV(8'f32, 0'f32, 2'f32, 0.5'f32, 0.15625'f32)
  tessellator.vertexUV(-8'f32, 0'f32, 2'f32, 0'f32, 0.15625'f32)
