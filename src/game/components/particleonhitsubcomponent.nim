import api
import game/components/componentstypes

proc destruct(self: ParticleOnHitSubcomponent) {.impl: "ParticleOnHitSubcomponent_destruct".} = discard

proc construct(self: ParticleOnHitSubcomponent) {.impl: "particleonhitsubcomponent_construct".} =
  self.onEntityHit = false
  self.onOtherHit = false
  self.numParticles = 1

proc readfromJSON(self: ParticleOnHitSubcomponent, json: var JsonValue) {.impl: "particleonhitsubcomponent_readfromJSON".} =
  self.particleType = GlobalScope.particleTypeFromString(json["particle_type"].asString("none"))
  self.onEntityHit = json["on_entity_hit"].asBool(self.onEntityHit)
  self.onOtherHit = json["on_other_hit"].asBool(self.onOtherHit)
  self.numParticles = json["num_particles"].asInt(1)

proc doOnHitEffect(self: ParticleOnHitSubcomponent, projectile: ProjectileComponent) {.impl: "particleonhitsubcomponent_doOnHitEffect".} =
  if int32(self.particleType) == 0:
    return
  let entity = projectile.entity
  let hit = entity.getProjectileComponent().hitResult
  var data = int32(self.particleType)
  if data == 0xc:
    let item = Item.lookupByName(projectile.entity.description.identifier.id, true)
    data = cast[int32]((uint32(cast[uint16](item.id)) shl 16) or 0xc'u32)
  let enabled = if hit.entity != nil: self.onEntityHit else: self.onOtherHit
  if not enabled:
    return
  var i = 0'i32
  while i < self.numParticles:
    entity.getLevel().broadcastLevelEvent(LevelEvent(0x7d9), entity.getPos(), data, nil)
    discard entity.getLevel().addParticle(self.particleType, entity.getPos(), Vec3(x: 0'f32, y: 0'f32, z: 0'f32), data)
    inc i
