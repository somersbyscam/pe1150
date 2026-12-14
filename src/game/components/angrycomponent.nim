import api

proc construct(self: var AngryComponent, mob: Mob) {.impl: "angrycomponent_construct".} =
  self.duration = 0
  self.mob = mob
  self.broadcastAnger = false
  self.angerStarted = false

proc initFromDefinition(self: var AngryComponent) {.impl: "angrycomponent_initFromDefinition".} =
  let d = self.mob.description.angry
  self.duration = d.duration
  self.broadcastAnger = d.broadcastAnger
  self.broadcastRange = d.broadcastRange
  self.angerStarted = false

proc calmDown(self: var AngryComponent) =
  self.mob.setStatusFlag(EntityFlags(0x18), false)
  self.mob.setTarget(nil)
  var params: VariantParameterList
  self.mob.initParams(params)
  let desc = self.mob.description
  discard desc[].executeTrigger(self.mob, desc.angry.calmEvent, params)

proc tick(self: var AngryComponent) {.impl: "angrycomponent_tick".} =
  self.mob.setStatusFlag(EntityFlags(0x18), true)
  if not self.angerStarted:
    self.angerStarted = true
    if self.mob.getTarget() == nil:
      let mob = self.mob
      mob.setTarget(mob.getLastHurtByMob())
    if self.broadcastAnger and self.mob.getTarget() != nil:
      let region = self.mob.getRegion()
      let typeId = self.mob.getEntityTypeId()
      let reach = float32(self.broadcastRange)
      let box = self.mob.aabb.grow(Vec3(x: reach, y: reach, z: reach))
      let list = region.getEntities(EntityType(typeId), box, self.mob)
      var target = self.mob.getLastHurtByMob()
      if EntityClassTree.isInstanceOf(self.mob.getTarget(), EntityType(0x100)):
        target = Mob(self.mob.getTarget())
      var i = 0
      while i < list[].len:
        let other = list[][i]
        if other.getTarget() == nil:
          if self.canAttack(Mob(other.get), target, true, false) and other.description != nil and not other.isTame():
            other.setTarget(self.mob.getTarget())
            if other.description.onFriendlyAnger != nil:
              var params: VariantParameterList
              self.mob.initParams(params)
              params.setMobParameter("other", other)
              discard other.description[].executeTrigger(other, other.description.onFriendlyAnger.trigger, params)
        inc i
  if self.mob.getTarget() == nil or not self.mob.getTarget().isAlive():
    self.calmDown()
  let duration = self.duration
  if duration >= 0:
    self.duration = duration - 1
    if duration < 2:
      self.calmDown()

proc setAngry(self: var AngryComponent, angry: bool) {.impl: "angrycomponent_setAngry".} =
  self.mob.setStatusFlag(EntityFlags(0x18), angry)

proc canAttack(self: var AngryComponent, attacker: Mob, target: Mob, a2: bool, a3: bool): bool {.impl: "angrycomponent_canAttack".} =
  if target == nil or target == attacker:
    return false
  if not target.isAlive():
    return false
  if not attacker.canAttack(target, a2):
    return false
  if attacker.getSourceUniqueID().id == -1:
    let isPlayer = target.hasCategory(EntityCategory(1))
    if not a2 and isPlayer:
      if Player(target).abilities.getBool(Abilities.INVULNERABLE):
        return false
      if int32(self.mob.getLevel().getDifficulty()) == 0:
        return false
  else:
    if attacker.getSourceUniqueID().id == target.getSourceUniqueID().id:
      return false
    if self.mob.getSourceUniqueID().id == target.getSourceUniqueID().id:
      return false
  if a3:
    if not self.mob.getSensing()[].canSee(target):
      return false
  true

proc restartTimer(self: var AngryComponent) {.impl: "angrycomponent_restartTimer".} =
  self.duration = self.mob.description.angry.duration
