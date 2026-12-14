import api
import aitypes

proc construct(self: FleeSunGoal, mob: Mob, speed: float32) {.impl: "fleesungoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.speed = speed
  self.setRequiredControlFlags(1)

proc canUse(self: FleeSunGoal): bool {.impl: "fleesungoal_canUse".} =
  let mob = self.mob
  if not mob.getRegion().getDimension2().isDay():
    return false
  if not mob.isOnFire():
    return false
  if not mob.getRegion().canSeeSky(ifloor(mob.pos.x), ftoi(mob.aabb.min.y), ifloor(mob.pos.z)):
    return false
  if mob.getNavigation().isNil:
    return false
  var pos = Vec3(x: 0, y: 0, z: 0)
  if not self.getHidePos(addr pos):
    return false
  self.wantedPos = pos
  true

proc getHidePos(self: FleeSunGoal, outPos: ptr Vec3): bool {.impl: "fleesungoal_getHidePos".} =
  let level = self.mob.getLevel()
  for attempt in 0 ..< 10:
    var pz = self.mob.pos.z
    var r = level.getRandom().genrand_int32()
    let fz = float32(int32(r mod 20'u32)) + (pz + -10.0'f32)
    let py = self.mob.aabb.min.y
    r = level.getRandom().genrand_int32()
    let fy = py + -3.0'f32 + float32(int32(r mod 6'u32))
    let px = self.mob.pos.x
    r = level.getRandom().genrand_int32()
    let fx = float32(int32(r mod 20'u32)) + (px + -10.0'f32)
    let p = BlockPos(x: ifloor(fx), y: ifloor(fy), z: ifloor(fz))
    if not self.mob.getRegion().canSeeSky(p) and not (self.mob.getWalkTargetValue(p) >= 0.0'f32):
      outPos[] = Vec3(x: float32(p.x), y: float32(p.y), z: float32(p.z))
      return true
  false

proc canContinueToUse(self: FleeSunGoal): bool {.impl: "fleesungoal_canContinueToUse".} =
  not self.mob.getNavigation().isDone()

proc start(self: FleeSunGoal) {.impl: "fleesungoal_start".} =
  discard self.mob.getNavigation().moveTo(self.wantedPos, self.speed)

proc appendDebugInfo(self: FleeSunGoal, info: var string) {.impl: "fleesungoal_appendDebugInfo".} =
  info.add "FleeSunGoal"

proc destruct(self: FleeSunGoal) {.impl: "fleesungoal_destruct".} =
  Goal_destruct(self)
