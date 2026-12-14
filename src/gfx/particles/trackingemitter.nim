import api
import gfxparticlestypes

proc construct(self: TrackingEmitter, region: BlockSource, kind: ParticleType) {.impl: "trackingemitter_construct".} =
  construct(Particle(self), region, kind)
  self.entityId.id = -1

proc normalTick(self: TrackingEmitter) {.impl: "trackingemitter_normalTick".} =
  if self.entityId.id == -1:
    return
  let entity = self.region.getLevel2().fetchEntity(self.entityId, false)
  if entity == nil:
    self.entityId.id = -1
    self.lifetime = 0
    return
  for i in 0 ..< 16:
    let a = nextFloat01(Particle.SharedRandom)
    let dx = a + -1'f32 + a
    let b = nextFloat01(Particle.SharedRandom)
    let dy = b + b + -1'f32
    let c = nextFloat01(Particle.SharedRandom)
    let dz = c + -1'f32 + c
    if not (dz * dz + dx * dx + dy * dy > 1'f32):
      let w = entity.width
      let px = entity.getPos().x
      let h = entity.height
      let minY = entity.aabb.min.y
      var p: Vec3
      p.z = (c * 0.5'f32 + -0.25'f32) * entity.width + entity.getPos().z
      p.x = (a * 0.5'f32 + -0.25'f32) * w + px
      p.y = (b * 0.5'f32 + 0.25'f32) * h + minY
      discard self.region.getLevel2().addParticle(self.emitKind, p, vec3(dx, b + b + -0.8'f32, dz), 0)

proc render(self: TrackingEmitter, tessellator: Tessellator, partialTicks: float32) {.impl: "trackingemitter_render".} =
  discard

proc init(self: TrackingEmitter, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "trackingemitter_init".} =
  self.lifetime = 3
  self.entityId.id = -1

proc setup(self: TrackingEmitter, entity: Entity, kind: ParticleType) {.impl: "trackingemitter_setup".} =
  self.entityId = entity.getUniqueID()
  self.emitKind = kind

proc destruct(self: TrackingEmitter) {.impl: "trackingemitter_destruct".} =
  discard
