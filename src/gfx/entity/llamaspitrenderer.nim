import ../models/gfxmodelstypes
import api

proc construct(self: LlamaSpitRenderer, a0: EntityRenderDispatcher, a1: Model, a2: MceTextureGroup, a3: float32) {.impl: "llamaspitrenderer_construct".} =
  construct(EntityRenderer(self), a0, a2, false)
  self.model = a1
  self.texture = a2.getTexture(ResourceLocation(path: "textures/entity/llama/spit"), false)

proc render(self: LlamaSpitRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "llamaspitrenderer_render".} =
  var mref = worldStack().push()
  matTranslate(mref.deref()[], pos.x, pos.y + 0.15'f32, pos.z)
  let rotation = entity.getInterpolatedRotation(partialTicks)
  glmRotate(mref.deref()[], rotation.y + -90'f32, 0, 1, 0)
  glmRotate(mref.deref()[], rotation.x, 0, 0, 1)
  self.model.activeTexture = addr self.texture
  self.model.render(entity, partialTicks, 0'f32, -0.1'f32, 0'f32, 0'f32, 0.0625'f32)
  destruct(mref)

proc destruct(self: LlamaSpitRenderer) {.impl: "llamaspitrenderer_destruct".} =
  destruct(self.texture)
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  EntityRenderer_destruct(self)
