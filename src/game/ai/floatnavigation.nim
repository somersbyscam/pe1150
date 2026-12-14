import api
import aitypes
import gamemath

proc travel(self: FloatNavigation, xa: var float32, za: var float32): bool {.impl: "floatnavigation_travel".} =
  let mob = self.mob
  if mob.isResting():
    return false
  if mob.isInWater():
    mob.move(mob.velocity)
    mob.velocity.x = mob.velocity.x * 0.8'f32
    mob.velocity.y = mob.velocity.y * 0.8'f32
    mob.velocity.z = 0.8'f32 * mob.velocity.z
  elif mob.isInLava():
    mob.move(mob.velocity)
    mob.velocity.x = mob.velocity.x * 0.5'f32
    mob.velocity.y = mob.velocity.y * 0.5'f32
    mob.velocity.z = 0.5'f32 * mob.velocity.z
  else:
    let region = mob.getRegion()
    var f = 0.91'f32
    if mob.onGround:
      let id0 = region.getBlockID(ifloor(mob.pos.x), ifloor(mob.aabb.min.y + -0.5'f32), ifloor(mob.pos.z))
      if id0.value != 0:
        discard Block.mBlocks[id0.value].getFriction()
      if mob.onGround:
        let id = region.getBlockID(ifloor(mob.pos.x), ifloor(mob.aabb.min.y + -0.5'f32), ifloor(mob.pos.z))
        if id.value == 0:
          f = 0.54600006'f32
        else:
          f = Block.mBlocks[id.value].getFriction() * 0.91'f32
    mob.move(mob.velocity)
    mob.velocity.x = mob.velocity.x * f
    mob.velocity.y = mob.velocity.y * f
    mob.velocity.z = f * mob.velocity.z
  mob.walkAnimSpeedOld = mob.walkAnimSpeed
  let dx = mob.pos.x - mob.posOld.x
  let dz = mob.pos.z - mob.posOld.z
  var d = sqrt(dz * dz + dx * dx) * 4.0'f32
  d = minss(d, 1.0'f32)
  mob.walkAnimSpeed = (d - mob.walkAnimSpeed) * 0.4'f32 + mob.walkAnimSpeed
  var yaw = (float32(arctan2(float64(mob.velocity.x), float64(mob.velocity.z))) * -180.0'f32) / aiPi
  mob.rot.y = yaw
  mob.yBodyRot = yaw
  let target = mob.getTarget()
  if target.isNil or 4096.0'f32 <= target.distanceToSqr(mob):
    yaw = (float32(arctan2(float64(mob.velocity.x), float64(mob.velocity.z))) * -180.0'f32) / aiPi
    mob.rot.y = yaw
  else:
    yaw = (float32(arctan2(float64(target.pos.x - mob.pos.x), float64(target.pos.z - mob.pos.z))) * -180.0'f32) / aiPi
    mob.rot.y = yaw
  mob.yBodyRot = yaw
  mob.yHeadRot = yaw
  false

proc destruct(self: FloatNavigation) {.impl: "floatnavigation_destruct".} =
  PathNavigation_destruct(self)
