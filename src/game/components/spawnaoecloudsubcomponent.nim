import api
import game/components/componentstypes

proc construct(self: SpawnAoECloudSubcomponent) {.impl: "spawnaoecloudsubcomponent_construct".} =
  self.potion = -1
  self.duration = 0
  self.particle = ParticleType(0x1b)
  self.reapplicationDelay = 0
  self.radius = 0
  self.radiusOnUse = -1.0
  self.color = Color.NIL
  self.affectOwner = true

proc destruct(self: SpawnAoECloudSubcomponent) {.impl: "spawnaoecloudsubcomponent_destruct".} = discard

proc readfromJSON(self: SpawnAoECloudSubcomponent, json: var JsonValue) {.impl: "spawnaoecloudsubcomponent_readfromJSON".} =
  self.potion = json["potion"].asInt(self.potion)
  self.radius = json["radius"].asFloat(self.radius)
  self.radiusOnUse = json["radius_on_use"].asFloat(self.radiusOnUse)
  self.duration = json["duration"].asInt(self.duration)
  self.particle = GlobalScope.particleTypeFromString(json["particle"].asString("mobspellambient"))
  if self.particle == ParticleType(0x29):
    discard jsonParseColor(json["color"], self.color)
  self.affectOwner = json["affect_owner"].asBool(self.affectOwner)
  self.reapplicationDelay = json["reapplication_delay"].asInt(self.reapplicationDelay)

proc doOnHitEffect(self: SpawnAoECloudSubcomponent, projectile: ProjectileComponent) {.impl: "spawnaoecloudsubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  if entity.getLevel().isClientSide():
    return
  if int32(entity.getEntityTypeId()) == 0x400065:
    self.potion = int32(cast[int16](cast[uint16](cast[ThrownPotion](entity).getPotionId() and 0xffff)))
  if self.potion == -1:
    return
  let potion = Potion.getPotion(self.potion)
  var color = MobEffect.DEFAULT_COLOR
  let effectId = potion[].getMobEffect()[].getId()
  if MobEffect.mMobEffects[effectId] != nil:
    color = MobEffect.mMobEffects[effectId].getColor()
    if self.particle == ParticleType(0x29) and self.color.a > 0:
      color = self.color
    let level = entity.getLevel()
    let region = entity.getRegion()
    let name = GlobalScope.entityTypeToString(EntityType(0x5f), EntityTypeNamespaceRules(1))
    let born = EntityFactory.createBornEntity(initEntityDefinitionIdentifier(name), entity)
    let added = level.addEntity(region, born)
    if added != nil:
      let cloud = cast[AreaEffectCloud](added)
      added.setOwner(entity.getOwnerId())
      cloud.setDuration(self.duration *% 20)
      cloud.setRadius(self.radius)
      cloud.setRadiusOnUse(self.radiusOnUse)
      cloud.setPotion(cast[int16](cast[uint16](self.potion and 0xffff)))
      cloud.setWaitTime(10)
      let radius = self.radius
      cloud.setRadiusPerTick(-radius / float32(cloud.getDuration()))
      cloud.addEffect(potion[].getMobEffect()[])
      cloud.setParticle(self.particle)
      cloud.setParticleColor(color)
      cloud.setAffectOwner(self.affectOwner)
      cloud.setReapplicationDelay(if MobEffect.mMobEffects[effectId].isInstantaneous(): 0'i32 else: self.reapplicationDelay)
  entity.getLevel().potionSplash(entity.getPos(), color, false)
