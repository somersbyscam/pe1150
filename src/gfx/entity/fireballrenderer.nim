import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: FireballRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: float32, a3: string) {.impl: "fireballrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: a3), false)
  self.scale = a2

proc render(self: FireballRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "fireballrenderer_render".} =
  var mref = worldStack().push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  matScale(mref.deref()[], self.scale)
  let yawAngle = 180'f32 - self.dispatcher.getCameraRot().y
  glmRotate(mref.deref()[], yawAngle, 0, 1, 0)
  let pitchAngle = -self.dispatcher.getCameraRot().x
  glmRotate(mref.deref()[], pitchAngle, 1, 0, 0)
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  tessellator.normal(0'f32, 1'f32, 0'f32)
  tessellator.vertexUV(-0.5'f32, -0.25'f32, 0'f32, 0'f32, 1'f32)
  tessellator.vertexUV(0.5'f32, -0.25'f32, 0'f32, 1'f32, 1'f32)
  tessellator.vertexUV(0.5'f32, 0.75'f32, 0'f32, 1'f32, 0'f32)
  tessellator.vertexUV(-0.5'f32, 0.75'f32, 0'f32, 0'f32, 0'f32)
  if not BaseEntityRenderer(self).forceTessellateIntercept():
    tessellator.draw(EntityShaderManager(self).getTransparentEntityMaterial(), self.texture)
  else:
    tessellator.triggerIntercept(EntityShaderManager(self).getTransparentEntityMaterial(), self.texture)
  destruct(mref)

proc destruct(self: FireballRenderer) {.impl: "fireballrenderer_destruct".} =
  destruct(self.texture)
  EntityRenderer_destruct(self)
