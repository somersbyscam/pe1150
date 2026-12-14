import api
import game/entity/entitytypes
import game/entity/entitydatautil
import game/ai/aitypes

proc construct(self: SendEventGoal, mob: Mob, spells: seq[SendEventData]) {.impl: "sendeventgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.target = initTempEPtr[Entity]()
  self.spells = spells
  self.delayTicks = 0
  self.castTicks = 0
  self.currentSpell = 0
  self.currentStage = 0
  self.cooldownStop = 0
  self.setRequiredControlFlags(11)

proc canUse(self: SendEventGoal): bool {.impl: "sendeventgoal_canUse".} =
  let spell = self.selectBestSpell()
  self.currentSpell = spell
  if spell < 0:
    return false
  if spell < int32(self.spells.len):
    return self.mob.getLevel().getCurrentTick().t >= self.cooldownStop
  false

proc selectBestSpell(self: SendEventGoal): int32 {.impl: "sendeventgoal_selectBestSpell".} =
  var params: VariantParameterList
  self.mob.initParams(params)
  var candidates: seq[int32] = @[]
  var targets: seq[Entity] = @[]
  var total = 0'i32
  for index in 0 ..< self.spells.len:
    let region = self.mob.getRegion()
    let reach = self.spells[index].maxActivationRange
    let found = region.getEntities(self.mob, self.mob.aabb.grow(Vec3(x: reach, y: reach, z: reach)))
    let count = found[].len
    var i = 0
    while i < count:
      let other = found[][i]
      params.setParameter("other", other)
      let distSqr = self.mob.distanceToSqr(other.pos)
      let far = self.spells[index].maxActivationRange
      if far < 0.0'f32 or not (distSqr > far * far):
        if self.spells[index].minActivationRange * self.spells[index].minActivationRange <= distSqr:
          if self.spells[index].filter.evaluate(self.mob, params):
            candidates.add int32(index)
            targets.add other
            total = ftrunc(float32(total) + self.spells[index].weight)
      inc i
  if candidates.len > 0 and total > 0:
    var roll = cast[int32](self.mob.random.genrand_int32() mod cast[uint32](total))
    for i in 0 ..< candidates.len:
      let index = candidates[i]
      let weight = self.spells[index].weight
      if not (float32(roll) >= weight):
        self.target.set(targets[i])
        return index
      roll = ftrunc(float32(roll) - weight)
  -1

proc canContinueToUse(self: SendEventGoal): bool {.impl: "sendeventgoal_canContinueToUse".} =
  if self.target.lock() == nil:
    return false
  let spell = self.getCurrentSpell()
  if spell == nil:
    return false
  if self.castTicks < 1:
    return self.currentStage < int32(spell.stages.len)
  true

proc getCurrentSpell(self: SendEventGoal): ptr SendEventData {.impl: "sendeventgoal_getCurrentSpell".} =
  if self.currentSpell >= 0 and self.currentSpell < self.spells.len.int32:
    addr self.spells[self.currentSpell]
  else:
    nil

proc start(self: SendEventGoal) {.impl: "sendeventgoal_start".} =
  self.currentStage = 0
  self.delayTicks = -1
  self.mob.getLevel().broadcastSoundEvent(self.mob.getRegion(), LevelSoundEvent(100), self.mob.getPos(), -1,
    EntityType(self.mob.getEntityTypeId()), false, false)
  let spell = self.getCurrentSpell()
  self.castTicks = spell.castDuration
  self.mob.entityData.setInt(0x4d, spell.particleColor)
  self.mob.setStatusFlag(EntityFlags(0x28), self.castTicks > 0)

proc stop(self: SendEventGoal) {.impl: "sendeventgoal_stop".} =
  self.setRequiredControlFlags(0xb)
  self.mob.setStatusFlag(EntityFlags(0x28), false)
  let now = self.mob.getLevel().getCurrentTick().t
  self.cooldownStop = now + cast[uint64](int64(self.spells[self.currentSpell].cooldownTime))

proc tick(self: SendEventGoal) {.impl: "sendeventgoal_tick".} =
  let spell = self.getCurrentSpell()
  if spell == nil:
    return
  let target = self.target.lock()
  let look = self.mob.getLookControl()
  let at = Vec3(x: target.pos.x, y: target.pos.y + target.getHeadHeight(), z: target.pos.z)
  look.setLookAt(at, 10.0'f32, self.mob.getMaxHeadXRot())
  dec self.castTicks
  if self.castTicks == 0:
    self.setRequiredControlFlags(8)
    self.mob.setStatusFlag(EntityFlags(0x28), false)
  if self.currentStage >= int32(spell.stages.len):
    return
  var timer = self.delayTicks + 1
  self.delayTicks = timer
  var stage = self.currentStage
  while true:

    while true:
      if timer < spell.stages[stage].delay:
        return
      var params: VariantParameterList
      target.description[].executeEvent(target, spell.stages[stage].eventName, params)
      timer = self.delayTicks - spell.stages[stage].delay
      self.delayTicks = timer
      let next = self.currentStage + 1
      self.currentStage = next
      if next < int32(spell.stages.len):
        stage = next
        break

proc destruct(self: SendEventGoal) {.impl: "sendeventgoal_destruct".} =
  self.spells = @[]
  self.target.destruct()
  Goal_destruct(self)

proc appendDebugInfo(self: SendEventGoal, info: var string) {.impl: "sendeventgoal_appendDebugInfo".} =
  info.add "SendEvent"
