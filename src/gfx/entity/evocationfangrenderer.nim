import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: EvocationFangRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "evocationfangrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/illager/fangs"), false)
  self.model = newEvocationFangModel()
  self.model.activeTexture = addr self.texture

proc render(self: EvocationFangRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "evocationfangrenderer_render".} =
  let progress = EvocationFang(entity).getAnimationProgress(partialTicks)
  if fne(progress, 0'f32):
    var scale = 2'f32
    if progress > 0.9'f32:
      scale = float32((1.0'f64 - float64(progress)) * 19.99999970197678'f64)
    var mref = worldStack().push()
    translatePos(mref.deref()[], pos.x, pos.y, pos.z)
    glmRotate(mref.deref()[], 90'f32 - entity.rot.y, 0, 1, 0)
    matScale(mref.deref()[], -scale, -scale, scale)
    let lowered = mref.deref()
    for i in 0 .. 3:
      lowered.m[12 + i] = lowered.m[12 + i] - lowered.m[4 + i] * 0.626'f32
    EntityShaderManager(self).setupShaderParameters(entity, partialTicks)
    EvocationFangModel_render(self.model, entity, progress, 0'f32, 0'f32, entity.rot.y, entity.rot.x, 0.03125'f32)
    destruct(mref)

proc destruct(self: EvocationFangRenderer) {.impl: "evocationfangrenderer_destruct".} =
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  destruct(self.texture)
  EntityRenderer_destruct(self)
