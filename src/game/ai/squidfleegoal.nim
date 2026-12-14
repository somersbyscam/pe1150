import api
import gamemath

proc canUse(self: SquidFleeGoal): bool {.impl: "squidfleegoal_canUse".} =
  let attacker = self.squid.getLastHurtByMob()
  let inWater = self.squid.isInWater()
  if attacker.isNil or not inWater:
    return false

  not (self.squid.distanceToSqr(attacker.getPos()) >= 100.0'f32)

proc canContinueToUse(self: SquidFleeGoal): bool {.impl: "squidfleegoal_canContinueToUse".} =
  self.canUse()

proc start(self: SquidFleeGoal) {.impl: "squidfleegoal_start".} =
  self.unkc = 0

proc stop(self: SquidFleeGoal) {.impl: "squidfleegoal_stop".} =
  discard

proc tick(self: SquidFleeGoal) {.impl: "squidfleegoal_tick".} =
  inc self.unkc
  let attacker = self.squid.getLastHurtByMob()
  let squid = self.squid
  var d = Vec3(x: squid.pos.x - attacker.pos.x, y: squid.pos.y - attacker.pos.y, z: squid.pos.z - attacker.pos.z)
  var top: int16
  var low: float32
  var high: float32
  squid.getWaterHeights(top, low, high)
  if not self.squid.checkForSteeringCollision(d, 3.0'f32, d):
    let len = sqrt(d.z * d.z + d.x * d.x + d.y * d.y)
    if 0.0'f32 < len:
      let inv = 1.0'f32 / len
      d.x = d.x * inv
      d.y = d.y * inv
      d.z = d.z * inv
      var k = 3.0'f32
      var apply = true
      if len > 5.0'f32:
        k = (5.0'f32 - len) * 0.2'f32 + 3.0'f32
        apply = k > 0.0'f32
      if apply:
        d.x = d.x * k
        d.y = d.y * k
        d.z = d.z * k
    if high < self.squid.pos.y and 0.0'f32 < d.y:
      d.y = 0.0'f32
    self.squid.tx = d.x * 0.05'f32
    self.squid.ty = d.y * 0.05'f32
    self.squid.tz = d.z * 0.05'f32
  let region = self.squid.getRegion()
  if self.unkc mod 10 == 5:
    let p = Vec3(x: self.squid.pos.x, y: self.squid.pos.y, z: self.squid.pos.z)
    discard region.getLevel2().addParticle(ParticleType(1), p, Vec3.ZERO, 0)

proc appendDebugInfo(self: SquidFleeGoal, info: var string) {.impl: "squidfleegoal_appendDebugInfo".} =
  info.add "SquidFlee"

proc destruct(self: SquidFleeGoal) {.impl: "squidfleegoal_destruct".} =
  Goal_destruct(self)
