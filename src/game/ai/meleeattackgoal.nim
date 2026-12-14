import api
import gameaiitems
import game/entity/entitytypes
import aitypes

proc construct(self: MeleeAttackGoal, mob: Mob, speed: float32, trackTarget: bool, attackTypes: EntityCategory, a4: int32, a5: float32) {.impl: "meleeattackgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.target = initTempEPtr[Entity]()
  self.attackTime = 20
  self.speed = speed
  self.trackTarget = trackTarget
  self.path = nil
  self.attackTypes = attackTypes
  self.unk38 = a4
  self.unk3c = a5
  self.unk40 = 0
  self.unk44 = 0
  self.unk48 = 0
  self.unk4c = 0
  self.setRequiredControlFlags(3)

proc destruct(self: MeleeAttackGoal) {.impl: "meleeattackgoal_destruct".} =
  self.path = nil
  self.target.unset()
  Goal_destruct(self)

proc canUse(self: MeleeAttackGoal): bool {.impl: "meleeattackgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  if self.mob.description.attack.isNil:
    return false
  let target = self.mob.getTarget()
  if target.isNil:
    return false
  if not target.isAlive():
    return false
  if int32(self.attackTypes) != 0 and not target.hasCategory(self.attackTypes):
    return false
  self.target.set(target)
  if not self.mob.isRiding():
    self.path = self.mob.getNavigation().createPath(self.target.lock())
    if self.path.isNil:
      return false
    if target.hasCategory(EntityCategory(1)):
      self.mob.setPersistent()
  true

proc canContinueToUse(self: MeleeAttackGoal): bool {.impl: "meleeattackgoal_canContinueToUse".} =
  let mob = self.mob
  if mob.description.attack.isNil:
    return false
  if self.unk38 > 0:
    if nextIntBound(mob.random, self.unk38) == 0:
      mob.setTarget(nil)
      return false
  let target = mob.getTarget()
  if target.isNil:
    return false
  let mine = self.target.lock()
  if target != mine or mine.isNil:
    return false
  if not target.isAlive():
    return false
  if mob.isRiding():
    return true
  if not self.trackTarget:
    return not mob.getNavigation().isDone()
  mob.isWithinRestriction(initBlockPos(target.pos.x, target.pos.y, target.pos.z))

proc start(self: MeleeAttackGoal) {.impl: "meleeattackgoal_start".} =
  let p = self.path
  self.path = nil
  discard self.mob.getNavigation().moveTo(p, self.speed)
  self.unk40 = 0

proc stop(self: MeleeAttackGoal) {.impl: "meleeattackgoal_stop".} =
  self.target.unset()
  self.mob.getNavigation().stop()

proc tick(self: MeleeAttackGoal) {.impl: "meleeattackgoal_tick".} =
  let target = self.target.lock()
  if target.isNil:
    return
  let ride = target.getRide()
  self.mob.getLookControl().setLookAt(target, 30.0'f32, 30.0'f32)
  var distSq: float32
  if ride.isNil:
    distSq = self.mob.distanceToSqr(Vec3(x: target.pos.x, y: target.aabb.min.y, z: target.pos.z))
  else:
    distSq = self.mob.distanceToSqr(Vec3(x: ride.pos.x, y: ride.aabb.min.y, z: ride.pos.z))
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
  let attacked = self.target.lock()
  self.mob.attackAnimation(attacked, attacked.distanceTo(self.mob))
  if not (distSq > reach) and self.attackTime < 1:
    self.attackTime = 0x14
    if itemUsable(self.mob.getCarriedItem()):
      self.mob.swing()
      let packet = EntityEventPacket(unk4: 2, unk8: 1, runtimeId: self.mob.getRuntimeID(), eventId: 4, data: 0)
      self.mob.getLevel().getPacketSender().send(packet)
    let attr = self.mob.getMutableAttribute(SharedAttributes.ATTACK_DAMAGE)
    attr.setDefaultValue(self.mob.description.attack.damage.getValue(self.mob.random), 2)
    discard Mob_doHurtTarget(self.mob, self.target.lock())
    if self.target.lock().hasCategory(EntityCategory(2)):
      let victim = Mob(self.target.lock())
      let name = self.mob.description.attack.effectName
      if name.len != 0:
        let effect = MobEffect.getByName(name)
        if not effect.isNil:
          victim.addEffect(initMobEffectInstance(effect.getId(),
            ftrunc(self.mob.description.attack.effectDuration * 20.0'f32)))
    if not self.mob.getAngryComponent().isNil:
      self.mob.getAngryComponent()[].restartTimer()

proc appendDebugInfo(self: MeleeAttackGoal, info: var string) {.impl: "meleeattackgoal_appendDebugInfo".} =
  info.add "MeleeAttack"
  if not self.mob.getAngryComponent().isNil:
    info.add " " & $self.mob.getAngryComponent().duration

proc getAttackReachSqr(self: MeleeAttackGoal): float32 {.impl: "meleeattackgoal_getAttackReachSqr".} =
  let mob = self.mob
  var f = if not (0.5'f32 > mob.width): mob.width else: 0.5'f32
  if mob.isRiding():
    let rw = mob.getRide().width
    let c = maxss(0.0'f32, rw)
    let m = if 1.39'f32 < rw: 1.39'f32 else: c
    f = maxss(f, m)
    f = f + 0.1'f32
  let fr = f * self.unk3c
  fr * fr + self.target.lock().width
