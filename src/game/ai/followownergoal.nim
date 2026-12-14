import api
import game/entity/entitytypes
import aitypes

proc construct(self: FollowOwnerGoal, mob: Mob, speed: float32, startDist: float32, stopDist: float32) {.impl: "followownergoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.owner = initTempEPtr[Entity]()
  self.speed = speed
  self.timeToRecalcPath = 0
  self.startDist = startDist
  self.stopDist = stopDist
  self.oldAvoidWater = false
  self.oldAvoidPortals = false

proc canUse(self: FollowOwnerGoal): bool {.impl: "followownergoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  if not self.mob.isTame():
    return false
  let owner = self.mob.getPlayerOwner()
  if owner.isNil:
    return false
  if self.mob.isSitting():
    return false
  if not (self.mob.distanceToSqr(owner) >= self.startDist * self.startDist):
    return false
  self.owner.set(owner)
  true

proc canContinueToUse(self: FollowOwnerGoal): bool {.impl: "followownergoal_canContinueToUse".} =
  let owner = self.owner.lock()
  if owner.isNil:
    return false
  if self.mob.isSitting():
    return false
  if self.mob.getNavigation().isDone():
    return false
  self.stopDist * self.stopDist < self.mob.distanceToSqr(owner)

proc start(self: FollowOwnerGoal) {.impl: "followownergoal_start".} =
  let nav = self.mob.getNavigation()
  self.timeToRecalcPath = 0
  self.oldAvoidWater = nav.getAvoidWater()
  self.oldAvoidPortals = nav.getAvoidPortals()
  nav.setAvoidWater(false)
  nav.setAvoidPortals(true)

proc stop(self: FollowOwnerGoal) {.impl: "followownergoal_stop".} =
  let nav = self.mob.getNavigation()
  self.owner.unset()
  nav.stop()
  nav.setAvoidWater(self.oldAvoidWater)
  nav.setAvoidPortals(self.oldAvoidPortals)

proc tick(self: FollowOwnerGoal) {.impl: "followownergoal_tick".} =
  let owner = self.owner.lock()
  if owner.isNil:
    return
  let mob = self.mob
  mob.getLookControl().setLookAt(owner, 10.0'f32, mob.getMaxHeadXRot())
  if mob.isSitting() or mob.isRiding():
    return
  let t = self.timeToRecalcPath
  self.timeToRecalcPath = t - 1
  if t >= 2:
    return
  self.timeToRecalcPath = 10
  let nav = mob.getNavigation()
  if nav.moveTo(owner, self.speed) or mob.isLeashed():
    return
  if not (mob.distanceToSqr(owner) >= 144.0'f32):
    return
  let region = owner.getRegion()
  let fx = ifloor(owner.pos.x)
  let fy = ifloor(owner.aabb.min.y)
  let fz = ifloor(owner.pos.z)
  for i in 0'i32 .. 4:
    let x = fx - 2 + i
    for j in 0'i32 .. 4:
      if (i >= 1 and i <= 3) and not (j == 0 or j >= 4):
        continue
      let z = fz - 2 + j
      if region.getMaterial(x, fy - 1, z).isSolid() and
          not region.getMaterial(x, fy, z).isSolid() and
          not region.getMaterial(x, fy, z).isLiquid() and
          not region.getMaterial(x, fy + 1, z).isSolid() and
          not region.getMaterial(x, fy + 1, z).isLiquid():
        mob.moveTo(Vec3(x: float32(x) + 0.5'f32, y: float32(fy), z: float32(z) + 0.5'f32), mob.rot)
        nav.stop()
        return

proc appendDebugInfo(self: FollowOwnerGoal, info: var string) {.impl: "followownergoal_appendDebugInfo".} =
  info.add "FollowOwner"

proc onPlayerDimensionChanged(self: FollowOwnerGoal, player: Player, dimension: DimensionId) {.impl: "followownergoal_onPlayerDimensionChanged".} =
  if self.mob.getPlayerOwner() == player and not self.mob.isSitting():
    if self.mob.isLeashed():
      if self.mob.getLeashHolder().id != player.getUniqueID().id:
        return
    self.mob.portalCooldown = self.mob.getPortalCooldown()
    self.mob.changeDimension(dimension)

proc destruct(self: FollowOwnerGoal) {.impl: "followownergoal_destruct".} =
  self.owner.unset()
  Goal_destruct(self)
