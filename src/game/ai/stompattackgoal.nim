import api
import game/entity/entitytypes
import aitypes

proc construct(self: StompAttackGoal, mob: Mob, speed: float32, trackTarget: bool, attackTypes: EntityCategory, a4: int32, a5: float32) {.impl: "stompattackgoal_construct".} =
  construct(MeleeAttackGoal(self), mob, speed, trackTarget, attackTypes, a4, a5)

proc destruct(self: StompAttackGoal) {.impl: "stompattackgoal_destruct".} =
  MeleeAttackGoal_destruct(self)

proc canUse(self: StompAttackGoal): bool {.impl: "stompattackgoal_canUse".} =
  MeleeAttackGoal_canUse(self)

proc canContinueToUse(self: StompAttackGoal): bool {.impl: "stompattackgoal_canContinueToUse".} =
  MeleeAttackGoal_canContinueToUse(self)

proc start(self: StompAttackGoal) {.impl: "stompattackgoal_start".} =
  MeleeAttackGoal_start(self)

proc stop(self: StompAttackGoal) {.impl: "stompattackgoal_stop".} =
  self.mob.setStatusFlag(EntityFlags(0x25), false)
  MeleeAttackGoal_stop(self)

proc tick(self: StompAttackGoal) {.impl: "stompattackgoal_tick".} =
  let target = self.target.lock()
  if target.isNil:
    return
  self.mob.getLookControl().setLookAt(target, 30.0'f32, 30.0'f32)
  let distSq = self.mob.distanceToSqr(Vec3(x: target.pos.x, y: target.aabb.min.y, z: target.pos.z))
  let reach = self.getAttackReachSqr()
  dec self.unk40
  block repath:
    if not self.trackTarget:
      if not self.mob.getSensing()[].canSee(target):
        break repath
    if self.mob.isRiding() and 0 < self.unk40:
      break repath
    if zfNe(self.unk44, 0.0'f32) or zfNe(self.unk48, 0.0'f32) or zfNe(self.unk4c, 0.0'f32):
      if not (target.distanceToSqr(Vec3(x: self.unk44, y: self.unk48, z: self.unk4c)) >= 1.0'f32):
        if 0.05'f32 <= nextFloat01(self.mob.random):
          break repath
    self.unk44 = target.pos.x
    self.unk48 = target.aabb.min.y
    self.unk4c = target.pos.z
    let r = self.mob.getLevel().getRandom().genrand_int32()
    self.unk40 = nextRepath(r, distSq)
    if not self.mob.getNavigation().moveTo(target, self.speed):
      self.unk40 = self.unk40 + 0xf
  var wait = self.attackTime - 1
  if wait < 0:
    wait = 0
  self.attackTime = wait
  if distSq > reach:
    self.attackTime = 0x14
    self.mob.setStatusFlag(EntityFlags(0x25), false)
    return
  let near = self.mob.distanceToSqr(Vec3(x: target.pos.x, y: target.aabb.min.y, z: target.pos.z))
  let w = self.mob.width + self.mob.width
  let limit = w * w + target.width
  let flag = self.mob.getStatusFlag(EntityFlags(0x25))
  if not (near > limit) and not (self.attackTime > 0) and flag:
    self.attackTime = 0x14
    self.mob.setStatusFlag(EntityFlags(0x25), false)
    let dmg = self.mob.getAttribute(SharedAttributes.ATTACK_DAMAGE).getCurrentValue()
    let source = newEntityDamageByEntitySource(self.mob, EntityDamageCause(2))
    discard target.hurt(source, ftrunc(dmg), true, false)
    return
  if near > limit + limit:
    return
  if self.attackTime < 1:
    self.attackTime = 0x14
    self.mob.setStatusFlag(EntityFlags(0x25), false)
  if self.attackTime > 10:
    return
  self.mob.setStatusFlag(EntityFlags(0x25), true)

proc appendDebugInfo(self: StompAttackGoal, info: var string) {.impl: "stompattackgoal_appendDebugInfo".} =
  info.add "StompAttack"
  if not self.mob.getAngryComponent().isNil:
    info.add " " & $self.mob.getAngryComponent().duration
