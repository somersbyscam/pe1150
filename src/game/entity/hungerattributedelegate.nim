import api

proc construct(self: HungerAttributeDelegate, instance: AttributeInstance, player: Player) {.impl: "hungerattributedelegate_construct".} =
  construct(AttributeInstanceDelegate(self), instance)
  self.unkc = 0
  self.unk10 = 0
  self.player = player

proc tick(self: HungerAttributeDelegate) {.impl: "hungerattributedelegate_tick".} =
  if self.player.isCreative():
    return
  let difficulty = int32(self.player.getLevel().getDifficulty())
  self.lastFood = self.getInstance().getCurrentValue()
  let food = self.getInstance().getCurrentValue()
  inc self.unk10
  if int32(self.player.getLevel().getDifficulty()) == 0 and self.unk10 mod 10 == 0 and
      self.getMutableInstance() != nil:
    self.getMutableInstance().addBuff(newInstantaneousAttributeBuff(1.0, AttributeBuffType(8)))

  if not (food >= 18.0'f32) or not self.player.isHurt():
    if not (food > 0.0'f32):
      inc self.unkc
      if self.unkc < 80:
        return
      let health = self.player.getHealth()
      if difficulty == 3 or health > 10 or (difficulty == 2 and self.player.getHealth() > 1):
        self.player.getMutableAttribute(SharedAttributes.HEALTH).addBuff(
          newInstantaneousAttributeBuff(-1.0, AttributeBuffType(0)))
        discard Entity(self.player).hurt(newEntityDamageSource(EntityDamageCause(16)), 1, true, false)
  else:
    inc self.unkc
    if self.unkc < 80:
      return
    self.player.getMutableAttribute(SharedAttributes.HEALTH).addBuff(
      newInstantaneousAttributeBuff(1.0, AttributeBuffType(3)))
    self.player.getMutableAttribute(Player.EXHAUSTION).addBuff(
      newInstantaneousAttributeBuff(3.0, AttributeBuffType(8)))
  self.unkc = 0

proc notify(self: HungerAttributeDelegate, kind: int64) {.impl: "hungerattributedelegate_notify".} =
  if kind != 0:
    return
  if self.player.isCreative():
    return
  let difficulty = int32(self.player.getLevel().getDifficulty())
  let saturation = self.player.getMutableAttribute(Player.SATURATION)
  if saturation == nil or not (saturation.getCurrentValue() > 0.0'f32):
    if difficulty == 0:
      return
    if self.getMutableInstance() == nil:
      return
    self.getMutableInstance().addBuff(newInstantaneousAttributeBuff(-1.0, AttributeBuffType(8)))
  else:
    saturation.addBuff(newInstantaneousAttributeBuff(-1.0, AttributeBuffType(8)))

proc destruct(self: HungerAttributeDelegate) {.impl: "hungerattributedelegate_destruct".} =
  discard
