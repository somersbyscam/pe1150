import api
import gfxparticlestypes

proc construct(self: TakeAnimationParticle, level: Level, item: ItemEntity, target: Entity, offset: Vec3) {.impl: "takeanimationparticle_construct".} =
  self.level = level
  let region = level.getPrimaryLocalPlayer().getRegion()
  self.item = newItemEntity(region, item.pos, item.item, 0, 0'f32, false)
  self.targetId = target.getUniqueID()
  self.offset = offset
  self.age = 0
  self.lifetime = 3
  self.item.item.set(int32(item.item.count))

proc render(self: TakeAnimationParticle, cameraPos: Vec3, partialTicks: float32, a2: float32) {.impl: "takeanimationparticle_render".} =
  var progress = (float32(self.age) + partialTicks) / float32(self.lifetime)
  let target = self.level.fetchEntity(self.targetId, false)
  if target == nil:
    return
  progress = progress * progress
  let start = self.item.pos
  let goal = target.getInterpolatedPosition(partialTicks)
  let x = (((goal.x - start.x) + self.offset.x) * progress + start.x) - cameraPos.x
  let y = (((goal.y - start.y) + self.offset.y) * progress + start.y) - cameraPos.y
  let z = (((goal.z - start.z) + self.offset.z) * progress + start.z) - cameraPos.z
  if a2 <= z * z + x * x + y * y:
    progress = 1'f32 - progress
    self.item.unkcc = progress
    self.item.unkd0 = progress
    EntityRenderDispatcher.getInstance().render(self.item, Vec3(x: x, y: y, z: z), self.item.rot.y, partialTicks)

proc normalTick(self: TakeAnimationParticle) {.impl: "takeanimationparticle_normalTick".} =
  inc self.age

proc isRemoved(self: TakeAnimationParticle): bool {.impl: "takeanimationparticle_isRemoved".} =
  self.lifetime <= self.age

proc destruct(self: TakeAnimationParticle) {.impl: "takeanimationparticle_destruct".} =
  self.item.destruct()
