import api
import game/components/componentstypes

proc construct(self: MobEffectSubcomponent) {.impl: "mobeffectsubcomponent_construct".} =
  self.effect = ""
  self.durationEasy = -1
  self.durationNormal = -1
  self.durationHard = -1
  self.amplifier = -1

proc readfromJSON(self: MobEffectSubcomponent, json: var JsonValue) {.impl: "mobeffectsubcomponent_readfromJSON".} =
  self.effect = json["effect"].asString(self.effect)
  self.durationEasy = json["durationeasy"].asInt(self.durationEasy)
  self.durationNormal = json["durationnormal"].asInt(self.durationNormal)
  self.durationHard = json["durationhard"].asInt(self.durationHard)
  self.amplifier = json["amplifier"].asInt(self.amplifier)

proc doOnHitEffect(self: MobEffectSubcomponent, projectile: ProjectileComponent) {.impl: "mobeffectsubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  let hit = projectile.hitResult
  if entity.getLevel().isClientSide():
    return
  let effect = MobEffect.getByName(self.effect)
  if effect == nil:
    return
  let inst = initMobEffectInstance(effect.getId())
  if hit.entity == nil:
    return
  if not EntityClassTree.isMob(EntityType(hit.entity.getEntityTypeId())):
    return
  let target {.cursor.} = Mob(hit.entity)
  if not target.canBeAffected(inst):
    return
  if target.getEntityTypeId() == 0x13f and int32(entity.getOwnerEntityType()) == 0x13f:
    if not entity.getLevel().getGameRules().getBool(GameRules.PVP):
      return
  if not effect.isInstantaneous():
    var duration = inst.getDuration()
    let difficulty = int32(entity.getLevel().getDifficulty())
    if difficulty == 1:
      duration = self.durationEasy
    elif difficulty == 2:
      duration = self.durationNormal
    elif difficulty == 3:
      duration = self.durationHard
    if duration < 0x15:
      return
    let id = inst.getId()
    if id == MobEffect.POISON.getId() or id == MobEffect.BLINDNESS.getId() or id == MobEffect.HUNGER.getId() or
        id == MobEffect.MOVEMENT_SLOWDOWN.getId() or id == MobEffect.WEAKNESS.getId() or id == MobEffect.WITHER.getId():
      let owner = entity.getLevel().fetchEntity(entity.getOwnerId(), false)
      if owner != nil:
        if owner.hasCategory(EntityCategory(1)):
          target.setLastHurtByPlayer(Player(owner))
        elif owner.hasCategory(EntityCategory(2)):
          target.setLastHurtByMob(Mob(owner))
    target.addEffect(initMobEffectInstance(inst.getId(), duration, self.amplifier))
    return
  let id = inst.getId()
  if id == MobEffect.HARM.getId() or (target.isInvertedHealAndHarm() and id == MobEffect.HEAL.getId()):
    target.setChainedDamageEffects(true)
    let source = newEntityDamageByEntitySource(entity, EntityDamageCause(0xe))
    discard target.hurt(source, 0, true, false)
  effect.applyInstantaneousEffect(entity, entity.getLevel().fetchEntity(entity.getOwnerId(), false), target,
    self.amplifier, 1'f32)

proc destruct(self: MobEffectSubcomponent) {.impl: "mobeffectsubcomponent_destruct".} = discard
