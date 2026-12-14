import api

proc construct(self: DragonDeathGoal, dragon: EnderDragon) {.impl: "dragondeathgoal_construct".} =
  construct(Goal(self))
  self.dragon = dragon

proc canUse(self: DragonDeathGoal): bool {.impl: "dragondeathgoal_canUse".} =
  0 < self.dragon.getHealth()

proc canContinueToUse(self: DragonDeathGoal): bool {.impl: "dragondeathgoal_canContinueToUse".} =
  0 < self.dragon.getHealth()

proc start(self: DragonDeathGoal) {.impl: "dragondeathgoal_start".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.dragon.setFlightSpeed(3.0'f32)
  self.dragon.setTurnSpeed(0.7'f32)
  self.time = 0

proc stop(self: DragonDeathGoal) {.impl: "dragondeathgoal_stop".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.dragon.setFlightSpeed(0.6'f32)

proc nextFloat(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc tick(self: DragonDeathGoal) {.impl: "dragondeathgoal_tick".} =
  self.time = self.time + 1
  if self.time mod 10 == 0:
    let dx = (self.dragon.getLevel().getRandom().nextFloat() + -0.5'f32) * 8.0'f32
    let dy = (self.dragon.getLevel().getRandom().nextFloat() + -0.5'f32) * 4.0'f32 + 2.0'f32
    let dz = (self.dragon.getLevel().getRandom().nextFloat() + -0.5'f32) * 8.0'f32
    let level = self.dragon.getLevel()
    let pos = Vec3(x: dx + self.dragon.pos.x, y: dy + self.dragon.pos.y, z: dz + self.dragon.pos.z)
    discard level.addParticle(ParticleType(0xf), pos, Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), 0)
  var target = self.dragon.getTargetPos()

  if not (target.x < 0.0'f32 or target.x > 0.0'f32) and not (target.y < 0.0'f32 or target.y > 0.0'f32) and
      not (target.z < 0.0'f32 or target.z > 0.0'f32):
    var podium = EndPodiumFeature.END_PODIUM_LOCATION
    podium.y = int32(self.dragon.getRegion().getAboveTopSolidBlock(podium, false, false))
    target = initVec3(podium)
    self.dragon.setTargetPos(target)
  let dragon = self.dragon
  let dx = dragon.pos.x - target.x
  let dy = dragon.pos.y - target.y
  let dz = dragon.pos.z - target.z
  let dist = dz * dz + dx * dx + dy * dy
  if dist >= 100.0'f32 and not (dist > 22500.0'f32) and not dragon.unkd8 and not dragon.unkd9:
    dragon.serializationSetHealth(1)
  else:
    dragon.serializationSetHealth(0)
    self.dragon.getLevel().broadcastEntityEvent(self.dragon, EntityEvent(0x25), 0)

proc appendDebugInfo(self: DragonDeathGoal, info: var string) {.impl: "dragondeathgoal_appendDebugInfo".} =
  info.add "DragonStrafePlayerGoal"

proc destruct(self: DragonDeathGoal) {.impl: "dragondeathgoal_destruct".} =
  Goal_destruct(self)
