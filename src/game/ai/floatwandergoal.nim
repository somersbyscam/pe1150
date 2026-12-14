import gamemath
import api
import aitypes

proc construct(self: FloatWanderGoal, mob: Mob, a1: float32, a2: float32, a3: float32) {.impl: "floatwandergoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.unkc = default(Vec3)
  self.unk18 = 0
  self.unk1c = a1
  self.unk20 = a2
  self.unk24 = a3
  self.setRequiredControlFlags(1)

proc canUse(self: FloatWanderGoal): bool {.impl: "floatwandergoal_canUse".} =
  not self.mob.getNavigation().isNil

proc tick(self: FloatWanderGoal) {.impl: "floatwandergoal_tick".} =
  let mob = self.mob
  let px = mob.pos.x
  let ox = self.unkc.x - px
  let oy = self.unkc.y - mob.pos.y
  let oz = self.unkc.z - mob.pos.z
  var dist = oz * oz + ox * ox + oy * oy
  if not (dist >= 1.0'f32) or dist > 3600.0'f32:
    var r = nextFloat01(mob.random)
    self.unkc.x = (r + -1.0'f32 + r) * self.unk1c + px
    let py = self.mob.pos.y
    r = nextFloat01(self.mob.random)
    self.unkc.y = py + self.unk24 + (r + -1.0'f32 + r) * self.unk20
    let pz = self.mob.pos.z
    r = nextFloat01(self.mob.random)
    self.unkc.z = (-1.0'f32 + r + r) * self.unk1c + pz
  let t = self.unk18
  self.unk18 = t - 1
  if t > 0:
    return
  self.unk18 = self.unk18 + int32(self.mob.random.genrand_int32() mod 5'u32) + 2
  var d = sqrt(dist)
  d = maxss(d, 0.1'f32)
  let inv = 1.0'f32 / d
  let step = Vec3(x: (self.unkc.x - self.mob.pos.x) * inv, y: (self.unkc.y - self.mob.pos.y) * inv,
    z: (self.unkc.z - self.mob.pos.z) * inv)
  var box = self.mob.aabb
  if d > 1.0'f32:
    var i = 2'i32
    while true:
      box.move(step)
      if self.mob.getRegion().fetchAABBs(box, true)[].len != 0:
        self.unkc = self.mob.pos
        return
      let f = float32(i)
      inc i
      if f >= d:
        break
  let nav = self.mob.getNavigation()
  discard nav.moveTo(self.unkc, self.mob.getSpeed())
  let mover = self.mob
  let speed = mover.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()

  mover.velocity.x = ox * inv * speed + mover.velocity.x
  mover.velocity.y = oy * inv * speed + mover.velocity.y
  mover.velocity.z = oz * inv * speed + mover.velocity.z

proc canReach(self: FloatWanderGoal, pos: Vec3, dist: float32): bool {.impl: "floatwandergoal_canReach".} =
  let inv = 1.0'f32 / dist
  let step = Vec3(x: (pos.x - self.mob.pos.x) * inv, y: (pos.y - self.mob.pos.y) * inv,
    z: inv * (pos.z - self.mob.pos.z))
  var box = self.mob.aabb
  if not (dist <= 1.0'f32):
    var i = 2'i32
    while true:
      box.move(step)
      if self.mob.getRegion().fetchAABBs(box, true)[].len != 0:
        return false
      let f = float32(i)
      inc i
      if f >= dist:
        break
  true

proc appendDebugInfo(self: FloatWanderGoal, info: var string) {.impl: "floatwandergoal_appendDebugInfo".} =
  info.add "FloatWander"

proc destruct(self: FloatWanderGoal) {.impl: "floatwandergoal_destruct".} =
  Goal_destruct(self)
