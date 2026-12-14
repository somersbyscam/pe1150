import ../models/gfxmodelstypes
import api

proc construct(self: SquidRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: float32) {.impl: "squidrenderer_construct".} =
  let model = newSquidModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/squid"), false)
  construct(MobRenderer(self), dispatcher, model, skin, a3)
  destruct(skin)

proc render(self: SquidRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "squidrenderer_render".} =
  MobRenderer_render(self, entity, pos, yaw, partialTicks)

proc setupRotations(self: SquidRenderer, entity: Entity, bob: float32, bodyYaw: float32, matrix: var Matrix, partialTicks: float32) {.impl: "squidrenderer_setupRotations".} =
  let squid = Squid(entity)
  let xPrev = squid.getXBodyRotO()
  let x = squid.getXBodyRot()
  let xPrev2 = squid.getXBodyRotO()
  let zPrev = squid.getZBodyRotO()
  let z = squid.getZBodyRot()
  let zPrev2 = squid.getZBodyRotO()
  glmRotate(matrix, 180'f32 - bodyYaw, 0, 1, 0)
  glmRotate(matrix, (x - xPrev2) * partialTicks + xPrev, 1, 0, 0)
  glmRotate(matrix, (z - zPrev2) * partialTicks + zPrev, 0, 1, 0)
  MobRenderer_setupRotations(self, entity, bob, 0'f32, matrix, partialTicks)

proc getBob(self: SquidRenderer, mob: Mob, partialTicks: float32): float32 {.impl: "squidrenderer_getBob".} =
  let squid = Squid(mob)
  let anglePrev = squid.getOldTentacleAngle()
  let angle = squid.getTentacleAngle()
  let anglePrev2 = squid.getOldTentacleAngle()
  (angle - anglePrev2) * partialTicks + anglePrev

proc destruct(self: SquidRenderer) {.impl: "squidrenderer_destruct".} =
  MobRenderer_destruct(self)
