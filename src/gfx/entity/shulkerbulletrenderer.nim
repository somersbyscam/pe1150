import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: ShulkerBulletRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model) {.impl: "shulkerbulletrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.texture = newMceTexturePtr()
  self.model = a2
  var loaded = textures.getTexture(ResourceLocation(path: "textures/entity/shulker/spark"), false)
  self.texture.assign(loaded)
  destruct(loaded)

proc destruct(self: ShulkerBulletRenderer) {.impl: "shulkerbulletrenderer_destruct".} =
  destruct(self.texture)
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  EntityRenderer_destruct(self)

proc render(self: ShulkerBulletRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "shulkerbulletrenderer_render".} =
  var mref = worldStack().push()
  let ticks = entity.tickCount
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  let phase = 0.1'f32 * (float32(ticks) + partialTicks) * mthSinScale()
  glmRotate(mref.deref()[], mthTable(ftoi(phase)) * 180'f32, 0, 1, 0)
  glmRotate(mref.deref()[], mthTable(ftoi(phase + 16384'f32)) * 180'f32, 1, 0, 0)
  glmRotate(mref.deref()[], mthTable(ftoi((float32(ticks) + partialTicks) * 0.15'f32 * mthSinScale())) * 360'f32, 0, 0, 1)
  EntityShaderManager(self).setupShaderParameters(entity, partialTicks)
  self.model.activeTexture = addr self.texture
  self.model.render(entity, partialTicks, 0'f32, 0'f32, entity.rot.y, entity.rot.x, 0.0625'f32)
  destruct(mref)
