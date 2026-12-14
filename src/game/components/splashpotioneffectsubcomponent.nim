import gamemath
import api
import game/components/componentstypes

proc construct(self: SplashPotionEffectSubcomponent) {.impl: "splashpotioneffectsubcomponent_construct".} = self.effect = -1

proc readfromJSON(self: SplashPotionEffectSubcomponent, json: var JsonValue) {.impl: "splashpotioneffectsubcomponent_readfromJSON".} =
  self.effect = json["effect"].asInt(self.effect)

proc effectAt(id: int32): MobEffect =
  if id >= 0 and id < int32(MobEffect.mMobEffects.len):
    MobEffect.mMobEffects[id]
  elif id == -1:
    MobEffect.LEVITATION
  else:
    nil

proc doOnHitEffect(self: SplashPotionEffectSubcomponent, projectile: ProjectileComponent) {.impl: "splashpotioneffectsubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  let hit = entity.getProjectileComponent().hitResult
  if entity.getLevel().isClientSide():
    return
  var potion = Potion.getPotion(self.effect)
  if potion == nil:
    potion = Potion.getPotion(0)
    if potion == nil:
      return
  let effectId = potion[].getMobEffectId()
  var color = MobEffect.DEFAULT_COLOR
  if effectAt(effectId) != nil:
    color = effectAt(effectId).getColor()
  let level = entity.getLevel()
  let instant = if effectAt(effectId) != nil: effectAt(effectId).isInstantaneous() else: false
  level.potionSplash(hit.pos, color, instant)
  let reach = entity.getProjectileComponent().splashRange
  let aux = entity.entityData.getShort(0x25)
  let splash = potion[].getMobEffect()[].getSplashEffect()
  let box = entity.aabb.grow(Vec3(x: reach, y: 0.5'f32 * reach, z: reach))
  let list = entity.getRegion().getEntities2(EntityType(0x100), box, false)[]
  if potion[].getMobEffectId() < 0:
    return
  let reachSq = reach * reach
  for cand in list:
    let distSq = entity.distanceToSqr(cand)
    if distSq >= reachSq:
      continue
    var scale = 1'f32
    if cand != hit.entity:
      scale = 1'f32 - sqrt(distSq) / reach
    if effectAt(effectId) == nil:
      if aux != 0:
        continue
      if cand.description.hurtWhenWet == nil:
        continue
      let source = newEntityDamageSource(EntityDamageCause(9))
      discard cand.hurt(source, 1, false, false)
      continue
    if cand.getEntityTypeId() == 0x13f and int32(entity.getOwnerEntityType()) == 0x13f:
      if not entity.getLevel().getGameRules().getBool(GameRules.PVP):
        continue
    let mob = Mob(cand.get)
    if effectAt(effectId).isInstantaneous():
      let before = mob.getHealth()
      let effect = effectAt(effectId)
      let owner = entity.getLevel().fetchEntity(entity.getOwnerId(), false)
      effect.applyInstantaneousEffect(entity, owner, mob, splash.getAmplifier(), scale)
      if effectAt(effectId).getId() != MobEffect.HARM.getId():
        continue
      if before == mob.getHealth():
        continue
      cand.setChainedDamageEffects(true)
      continue
    let fduration = float32(splash.getDuration()) * scale + 0.5'f32
    let duration = if fduration != fduration or fduration >= 2147483648.0'f32 or fduration < -2147483648.0'f32: low(int32)
                   else: ftoi(fduration)
    if duration < 0x15:
      continue
    if splash.getId() == MobEffect.POISON.getId() or splash.getId() == MobEffect.BLINDNESS.getId() or
        splash.getId() == MobEffect.HUNGER.getId() or splash.getId() == MobEffect.MOVEMENT_SLOWDOWN.getId() or
        splash.getId() == MobEffect.WEAKNESS.getId() or splash.getId() == MobEffect.WITHER.getId():
      let owner = entity.getLevel().fetchEntity(entity.getOwnerId(), false)
      if owner != nil:
        if owner.hasCategory(EntityCategory(1)):
          mob.setLastHurtByPlayer(Player(owner))
          if EntityClassTree.isInstanceOf(cand, EntityType(0xb2d)) and
              EntityClassTree.isInstanceOf(entity, EntityType(0x400056)) and
              splash.getId() == MobEffect.POISON.getId():
            let packet = newEventPacket(Player(owner), MinecraftEventingAchievementIds(0x36), true)
            Player(owner).sendEventPacket(packet)
        elif owner.hasCategory(EntityCategory(2)):
          mob.setLastHurtByMob(Mob(owner))
    mob.addEffect(initMobEffectInstance(splash.getId(), duration, splash.getAmplifier()))

proc destruct(self: SplashPotionEffectSubcomponent) {.impl: "splashpotioneffectsubcomponent_destruct".} = discard
