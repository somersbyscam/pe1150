import api

proc construct(self: HealthAttributeDelegate, instance: AttributeInstance, mob: Mob) {.impl: "healthattributedelegate_construct".} =
  construct(AttributeInstanceDelegate(self), instance)
  self.unkc = 0
  self.mob = mob

proc tick(self: HealthAttributeDelegate) {.impl: "healthattributedelegate_tick".} =
  inc self.unkc
  if self.mob.hasCategory(EntityCategory(1)):
    if not self.mob.getLevel().isClientSide():
      if int32(self.mob.getLevel().getDifficulty()) == 0 and self.unkc mod 20 == 0:
        if self.getMutableInstance() != nil:
          self.getMutableInstance().addBuff(newInstantaneousAttributeBuff(1.0, AttributeBuffType(3)))

proc change(self: HealthAttributeDelegate, oldValue: float32, newValue: float32, info: AttributeBuffInfo): bool {.impl: "healthattributedelegate_change".} =
  let a = 1.1920929e-07'f32 + oldValue
  var before = ftoi(a)
  if a < float32(before):
    before = before -% 1
  let b = newValue + 1.1920929e-07'f32
  var after = ftoi(b)
  if b < float32(after):
    after = after -% 1
  let delta = before -% after
  let rawKind = int32(info.kind)
  var kind = rawKind
  if self.mob.isInvertedHealAndHarm():
    if rawKind == 4:
      kind = 3
    elif rawKind == 3 and delta >= 0:
      kind = 4
  if not self.mob.getLevel().isClientSide() and self.mob.getDamageSensorComponent() != nil:
    let attacker = self.mob.getLevel().fetchEntity(info.source, false)
    let cause = AttributeBuff.buffTypeToDamageCause(info.kind)
    if int32(cause) != -1:
      if not self.mob.getDamageSensorComponent()[].recordDamage(attacker, cause, delta, after == 0):
        return false
  if before == after:
    return true
  case kind
  of 0:
    return self.mob.hurtEffects(newEntityDamageSource(EntityDamageCause(16)), delta, true, false)
  of 3:
    self.mob.healEffects(delta)
    return true
  of 4, 5:
    if info.source.id != -1:
      let attacker = self.mob.getRegion().getLevel2().fetchEntity(info.source, false)

      if attacker.getEntityTypeId() == 0x13f:
        self.mob.setLastHurtByPlayer(Player(attacker))
      return self.mob.hurtEffects(newEntityDamageByEntitySource(attacker, EntityDamageCause(14)), delta, true, false)
    return self.mob.hurtEffects(newEntityDamageSource(EntityDamageCause(14)), delta, true, false)
  of 6:
    return self.mob.hurtEffects(newEntityDamageSource(EntityDamageCause(15)), delta, true, false)
  of 7:
    if not (newValue >= 1.0'f32):
      return false
    return self.mob.hurtEffects(newEntityDamageSource(EntityDamageCause(14)), delta, true, false)
  of 8:
    if delta < 0:
      self.mob.healEffects(delta)
    elif delta > 0:
      discard self.mob.hurtEffects(newEntityDamageSource(EntityDamageCause(14)), delta, true, false)
    return true
  else:
    return true

proc getBuffValue(self: HealthAttributeDelegate, buff: AttributeBuff): float32 {.impl: "healthattributedelegate_getBuffValue".} =
  if self.mob.isInvertedHealAndHarm() and
      (int32(buff.getType()) == 3 or int32(buff.getType()) == 4):
    return -buff.getAmount()
  let kind = cast[uint32](int32(buff.getType()))
  if kind > 7 or ((0xb0'u32 shr (kind and 0x1f)) and 1) == 0:
    return buff.getAmount()
  let source = newEntityDamageSource(EntityDamageCause(14))
  float32(self.mob.getDamageAfterMagicAbsorb(source, ftoi(buff.getAmount())))

proc destruct(self: HealthAttributeDelegate) {.impl: "healthattributedelegate_destruct".} =
  discard
