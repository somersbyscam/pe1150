import gamemath
import api
import aitypes
import game/entity/entitytypes
import game/mobs/gamemobsutil

proc construct(self: RangedAttackGoal, mob: Mob, speed: float32, intervalMin: int32, intervalMax: int32, attackRadius: float32, a5: int32, a6: int32, a7: int32, a8: int32) {.impl: "rangedattackgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.target = initTempEPtr[Entity]()
  self.unk24 = 0
  self.speed = speed
  self.unk2c = 0
  self.attackIntervalMin = intervalMin
  self.attackIntervalMax = intervalMax
  self.attackRadius = attackRadius
  self.attackRadiusSq = attackRadius * attackRadius
  self.unk40 = a5 > 0
  self.unk44 = a5
  self.unk48 = a6
  self.unk4c = 0
  self.unk50 = a7
  self.unk54 = 0
  self.unk58 = a8
  self.unk5c = 0
  self.setRequiredControlFlags(3)

proc canUse(self: RangedAttackGoal): bool {.impl: "rangedattackgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  let target = self.mob.getTarget()
  if target.isNil:
    return false
  if not target.isAlive():
    return false
  self.target.set(target)
  if target.hasCategory(EntityCategory(1)):
    self.mob.setPersistent()
  true

proc canContinueToUse(self: RangedAttackGoal): bool {.impl: "rangedattackgoal_canContinueToUse".} =
  if self.canUse():
    return true
  not self.mob.getNavigation().isDone()

proc stop(self: RangedAttackGoal) {.impl: "rangedattackgoal_stop".} =
  self.target.unset()
  self.unk2c = 0
  self.mob.setCharged(false)

proc nextAttackDelay(self: RangedAttackGoal, ratio: float32): int32 {.raises: [].} =
  ifloor(float32(self.attackIntervalMin) + float32(self.attackIntervalMax - self.attackIntervalMin) * ratio)

proc tick(self: RangedAttackGoal) {.impl: "rangedattackgoal_tick".} =
  let target = self.target.lock()
  if target.isNil:
    return
  if not target.isAlive():
    return
  let distSq = self.mob.distanceToSqr(Vec3(x: target.pos.x, y: target.aabb.min.y, z: target.pos.z))
  let seen = self.mob.getSensing()[].canSee(target)
  self.unk2c = if seen: self.unk2c + 1 else: 0
  let nav = self.mob.getNavigation()
  if self.unk2c < 20 or self.attackRadiusSq < distSq:
    discard nav.moveTo(target, self.speed)
  else:
    nav.stop()
  self.mob.getLookControl().setLookAt(target, 30.0'f32, 30.0'f32)
  if 0 < self.unk54:
    let t = self.unk5c
    self.unk5c = t - 1
    if t > 1:
      return
    if not (seen and not (distSq > self.attackRadiusSq)):
      return
    if not self.mob.getShooterComponent().isNil:
      self.mob.getShooterComponent().onShoot()
    if not self.unk40:
      if not self.mob.getAngryComponent().isNil:
        self.mob.getAngryComponent()[].restartTimer()
      let ratio = sqrt(distSq) / self.attackRadius
      self.unk24 = self.nextAttackDelay(ratio)
      let power = if 1.0'f32 < ratio: 1.0'f32 else: maxss(ratio, 0.10000000149011612'f32)
      self.mob.performRangedAttack(target, power)
    let n = self.unk54
    self.unk54 = n - 1
    if n < 2:
      return
    self.unk5c = self.unk58
    return
  if not self.unk40:
    let n = self.unk24
    self.unk24 = n - 1
    if self.unk24 == 0:
      self.unk54 = self.unk50
      self.unk5c = 0
      return
    if n < 1:
      self.unk24 = self.nextAttackDelay(sqrt(distSq) / self.attackRadius)
    return
  block charge:
    if not seen:
      self.unk4c = self.unk4c - 1
    else:
      self.unk4c = self.unk4c + 1
      if self.unk4c < self.unk44:
        break charge
      self.unk54 = self.unk50
      self.unk5c = 0
      self.unk4c = self.unk4c - self.unk44 * 2
  if not self.mob.getLevel().isClientSide():
    let charged = self.unk48 < self.unk4c
    if cast[uint8](self.mob.entityData.getInt8(0x16)) != uint8(charged):
      self.mob.setData(0x16, int8(charged))
    if self.unk48 < self.unk4c:
      self.mob.setCharged(true)
      self.mob.playSynchronizedSound(LevelSoundEvent(0x29), self.mob.getAttachPos(EntityLocation(3)), -1, false)
    else:
      self.mob.setCharged(false)

proc setAttackInterval(self: RangedAttackGoal, interval: int32) {.impl: "rangedattackgoal_setAttackInterval".} =
  self.attackIntervalMax = interval
  self.attackIntervalMin = interval

proc appendDebugInfo(self: RangedAttackGoal, info: var string) {.impl: "rangedattackgoal_appendDebugInfo".} =
  info.add "RangedAttack"

proc destruct(self: RangedAttackGoal) {.impl: "rangedattackgoal_destruct".} =
  self.target.unset()
  Goal_destruct(self)
