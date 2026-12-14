import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: WitherSkullRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "witherskullrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.model = newSkeletonHeadModel(0'i32, 35'i32, 64'i32, 64'i32)
  self.textures[0] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/wither_boss/wither"), false)
  self.textures[1] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/wither_boss/wither_invulnerable"), false)

proc render(self: WitherSkullRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "witherskullrenderer_render".} =
  var mref = worldStack().push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  let rotation = entity.getInterpolatedRotation(partialTicks)
  glmRotate(mref.deref()[], rotation.y, 0, 1, 0)
  let flipped = mref.deref()
  for i in 0 .. 11:
    flipped.m[i] = -flipped.m[i]
  EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, false)
  var index = 0
  if WitherSkull(entity).isDangerous():
    index = 1
  self.model.activeTexture = addr self.textures[index]
  self.model.unk3c.render(Model(self.model), 0.0625'f32, false)
  destruct(mref)

proc rotlerp(self: WitherSkullRenderer, a: float32, b: float32, t: float32): float32 {.impl: "witherskullrenderer_rotlerp".} =
  var delta = b - a

  while not (delta >= -180'f32):
    delta = delta + 360'f32
  while 180'f32 <= delta:
    delta = delta + -360'f32
  delta * t + a

proc destruct(self: WitherSkullRenderer) {.impl: "witherskullrenderer_destruct".} =
  destruct(self.textures[1])
  destruct(self.textures[0])
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  EntityRenderer_destruct(self)
