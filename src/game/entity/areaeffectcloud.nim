import gamemath
import api
import "entitydatautil"

proc construct(self: AreaEffectCloud, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "areaeffectcloud_construct".} =
  construct(Entity(self), definitions, identifier)
  self.ownerId = EntityUniqueID(id: 0)
  self.unkcec = false
  self.affectOwner = true
  self.waitTime = 0
  self.duration = 0
  self.durationOnUse = 0
  self.reapplicationDelay = 0
  self.radiusOnUse = 0
  self.radiusPerTick = -1.0'f32
  self.mobEffects = @[]
  self.victims = initHashMap[EntityUniqueID, int32]()
  self.entityData.defineFloat(0x3d, 0.5'f32)
  self.entityData.defineInt(0x3e, 0)
  self.entityData.defineInt(0x3f, 0x1b)
  self.entityData.defineShort(0x25, 0)
  self.entityData.defineInt(8, 0)
  self.unkf4 = 0x3d

proc reloadHardcoded(self: AreaEffectCloud, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "areaeffectcloud_reloadHardcoded".} =
  self.unkd4 = true
  self.fireImmune = true

proc setRadius(self: AreaEffectCloud, radius: float32) {.impl: "areaeffectcloud_setRadius".} =
  var r = 0.0'f32
  r = maxss(0.0'f32, radius)
  self.entityData.setFloat(0x3d, r)
  self.setSize(r + r, 1.0'f32)

proc getRadius(self: AreaEffectCloud): float32 {.impl: "areaeffectcloud_getRadius".} =
  self.entityData.getFloat(0x3d)

proc setPotion(self: AreaEffectCloud, potion: int16) {.impl: "areaeffectcloud_setPotion".} =
  self.entityData.setShort(0x25, potion)

proc getPotion(self: AreaEffectCloud): int32 {.impl: "areaeffectcloud_getPotion".} =
  int32(self.entityData.getShort(0x25))

proc addEffect(self: AreaEffectCloud, effect: MobEffectInstance) {.impl: "areaeffectcloud_addEffect".} =
  self.mobEffects.add effect

proc getParticle(self: AreaEffectCloud): int32 {.impl: "areaeffectcloud_getParticle".} =
  self.entityData.getInt(0x3f)

proc setParticle(self: AreaEffectCloud, particle: ParticleType) {.impl: "areaeffectcloud_setParticle".} =
  self.entityData.setInt(0x3f, int32(particle))

proc setWaiting(self: AreaEffectCloud, waiting: int32) {.impl: "areaeffectcloud_setWaiting".} =
  self.entityData.setInt(0x3e, waiting)

proc isWaiting(self: AreaEffectCloud): bool {.impl: "areaeffectcloud_isWaiting".} =
  self.entityData.getInt(0x3e) != 0

proc setDuration(self: AreaEffectCloud, duration: int32) {.impl: "areaeffectcloud_setDuration".} =
  self.duration = duration

proc getDuration(self: AreaEffectCloud): int32 {.impl: "areaeffectcloud_getDuration".} =
  self.duration

proc setRadiusOnUse(self: AreaEffectCloud, radius: float32) {.impl: "areaeffectcloud_setRadiusOnUse".} =
  self.radiusOnUse = radius

proc getRadiusOnUse(self: AreaEffectCloud): float32 {.impl: "areaeffectcloud_getRadiusOnUse".} =
  self.radiusOnUse

proc setRadiusPerTick(self: AreaEffectCloud, radius: float32) {.impl: "areaeffectcloud_setRadiusPerTick".} =
  self.radiusPerTick = radius

proc getRadiusPerTick(self: AreaEffectCloud): float32 {.impl: "areaeffectcloud_getRadiusPerTick".} =
  self.radiusPerTick

proc setDurationOnUse(self: AreaEffectCloud, duration: int32) {.impl: "areaeffectcloud_setDurationOnUse".} =
  self.durationOnUse = duration

proc getDurationOnUse(self: AreaEffectCloud): int32 {.impl: "areaeffectcloud_getDurationOnUse".} =
  self.durationOnUse

proc setWaitTime(self: AreaEffectCloud, waitTime: int32) {.impl: "areaeffectcloud_setWaitTime".} =
  self.waitTime = waitTime

proc getWaitTime(self: AreaEffectCloud): int32 {.impl: "areaeffectcloud_getWaitTime".} =
  self.waitTime

proc setReapplicationDelay(self: AreaEffectCloud, delay: int32) {.impl: "areaeffectcloud_setReapplicationDelay".} =
  self.reapplicationDelay = delay

proc getReapplicationDelay(self: AreaEffectCloud): int32 {.impl: "areaeffectcloud_getReapplicationDelay".} =
  self.reapplicationDelay

proc setOwner(self: AreaEffectCloud, id: EntityUniqueID) {.impl: "areaeffectcloud_setOwner".} =
  self.ownerId = id

proc applyRadius(self: AreaEffectCloud, clamped: float32) =
  self.entityData.setFloat(0x3d, clamped)
  self.setSize(clamped + clamped, 1.0'f32)

proc normalTick(self: AreaEffectCloud) {.impl: "areaeffectcloud_normalTick".} =
  let level = self.getLevel()
  Entity_normalTick(self)
  var radius = self.entityData.getFloat(0x3d)
  let rnd = addr level.getRandom()
  if self.entityData.getInt(0x3e) == 0:
    self.spawnParticles(rnd[], cast[uint32](truncToInt(radius * radius * 0.5'f32 * Math.PI)), radius)
  elif (rnd[].genrand_int32() and 0x8000000'u32) != 0:
    self.spawnParticles(rnd[], 2, 0.20000000298023224'f32)
  if level.isClientSide():
    return
  let ticks = self.tickCount
  let wait = self.waitTime
  if ticks >= self.duration +% wait:
    self.remove()
    return
  let waiting = ticks < wait
  if waiting != (self.entityData.getInt(0x3e) != 0):
    self.entityData.setInt(0x3e, int32(waiting))
  if waiting:
    return
  let perTick = self.radiusPerTick
  if perTick < 0.0'f32 or perTick > 0.0'f32:
    radius = perTick + radius
    if not (radius >= 0.5'f32):
      self.remove()
      return
    self.applyRadius(maxss(0.0'f32, radius))
  if self.tickCount mod 5 != 0:
    return
  var node = self.victims.firstNode()
  while node != 0:
    let next = self.victims.nextNode(node)
    if self.tickCount >= self.victims.nodeVal(node):
      self.victims.delNode(node)
    node = next
  if self.mobEffects.len == 0:
    self.victims.clear()
    return
  let box = self.aabb.grow(Vec3(x: radius, y: 0.5'f32 * radius, z: radius))
  let found = self.getRegion().getEntities2(EntityType(0x100), box, false)
  let count = found[].len
  var i = 0
  while i < count:
    let target = found[][i]
    inc i
    if not self.affectOwner:
      let owner = self.getOwnerId()
      if target.getUniqueID().id == owner.id:

        return
    if target.getUniqueID() in self.victims:
      continue
    if self.distanceToSqr(target) > radius * radius:
      continue
    let id = target.getUniqueID()
    let until = self.reapplicationDelay +% self.tickCount
    if id notin self.victims:
      self.victims[id] = until
    let effectCount = self.mobEffects.len
    var k = 0
    while k < effectCount:
      let effect = addr self.mobEffects[k]
      inc k
      let effectId = effect[].getId()
      let kind = MobEffect.mMobEffects[effectId]
      if not kind.isInstantaneous():
        let duration = truncToInt(float32(effect[].getDuration()) * 0.25'f32)
        var applied = initMobEffectInstance(kind.getId(), duration, effect[].getAmplifier())
        Mob(target.get).addEffect(applied)
      elif Mob(target.get).canBeAffected(effect[]):
        let owner = level.fetchEntity(self.ownerId, false)
        kind.applyInstantaneousEffect(self, owner, Mob(target.get), effect[].getAmplifier(), 0.5'f32)
    var grown = radius
    let onUse = self.radiusOnUse
    if onUse < 0.0'f32 or onUse > 0.0'f32:
      grown = onUse + radius
      if not (grown >= 0.5'f32):
        self.remove()
        return
      self.applyRadius(maxss(grown, 0.0'f32))
    if self.duration != 0:
      let left = int64(self.duration) + int64(self.durationOnUse)
      self.duration = self.duration +% self.durationOnUse
      if left <= 0:
        self.remove()
        return
    radius = grown

proc spawnParticles(self: AreaEffectCloud, random: var Random, count: uint32, radius: float32) {.impl: "areaeffectcloud_spawnParticles".} =
  let kind = self.getParticle()
  var color = cast[uint32](self.entityData.getInt(8))
  # render dragon breath without changing synced effect data
  if kind == 0x29 and color == 0xff430a09'u32 and self.getPotion() == 23:
    color = 0xffdc00ef'u32
  var left = count
  while left != 0:
    let angle = unitFloat(random.genrand_int32()) * Math.TAU
    let dist = sqrt(unitFloat(random.genrand_int32())) * radius
    let scaled = angle * Math.mSinScale
    let cosine = Math.mSin[truncToInt(scaled + 16384.0'f32) and 0xffff]
    let sine = Math.mSin[truncToInt(scaled) and 0xffff]
    let level = self.getLevel()
    let pos = self.getPos()
    let at = Vec3(x: cosine * dist + pos.x, y: pos.y, z: dist * sine + pos.z)
    let particle = level.addParticle(ParticleType(kind), at, Vec3.ZERO, 0)
    if particle != nil:
      if color == 0:
        self.applyParticleColor(particle)
      else:
        let scale = 0.003921568859368563'f32
        particle.color = Color(r: float32((color shr 16) and 0xff) * scale, g: float32((color shr 8) and 0xff) * scale,
                               b: float32(color and 0xff) * scale, a: float32(color shr 24) * scale)
    dec left

proc getEntityTypeId(self: AreaEffectCloud): int32 {.impl: "areaeffectcloud_getEntityTypeId".} =
  0x5f

proc addAdditionalSaveData(self: AreaEffectCloud, a0: CompoundTag) {.impl: "areaeffectcloud_addAdditionalSaveData".} =
  a0.putInt("Age", self.tickCount)
  a0.putInt("Duration", self.duration)
  a0.putInt("WaitTime", self.waitTime)
  a0.putInt("ReapplicationDelay", self.reapplicationDelay)
  a0.putInt("DurationOnUse", self.durationOnUse)
  a0.putFloat("RadiusOnUse", self.radiusOnUse)
  a0.putFloat("RadiusPerTick", self.radiusPerTick)
  a0.putFloat("Radius", self.entityData.getFloat(0x3d))
  a0.putInt64("OwnerId", self.ownerId.id)
  a0.putShort("PotionId", self.entityData.getShort(0x25))
  a0.putInt("ParticleId", self.entityData.getInt(0x3f))
  let list = newListTag()
  for effect in self.mobEffects:
    list.add(effect.save())
  a0.put("mobEffects", list)
  a0.putInt("ParticleColor", self.entityData.getInt(8))

proc readAdditionalSaveData(self: AreaEffectCloud, a0: CompoundTag) {.impl: "areaeffectcloud_readAdditionalSaveData".} =
  self.tickCount = a0.getInt("Age")
  self.duration = a0.getInt("Duration")
  self.waitTime = a0.getInt("WaitTime")
  self.reapplicationDelay = a0.getInt("ReapplicationDelay")
  self.durationOnUse = a0.getInt("DurationOnUse")
  self.radiusOnUse = a0.getFloat("RadiusOnUse")
  self.radiusPerTick = a0.getFloat("RadiusPerTick")
  self.ownerId = EntityUniqueID(id: a0.getInt64("OwnerID"))
  self.entityData.setShort(0x25, a0.getShort("PotionId"))
  var radius = a0.getFloat("Radius")
  radius = maxss(radius, 0.0'f32)
  self.applyRadius(radius)
  self.entityData.setInt(0x3f, a0.getInt("ParticleId"))
  if a0.contains("mobEffects", TagType(9)):
    let list = a0.getList("mobEffects")
    var i = 0'i32
    while i < list.size():
      self.mobEffects.add(MobEffectInstance.load(CompoundTag(list.get(i))))
      inc i
  self.entityData.setInt(8, a0.getInt("ParticleColor"))

proc getShadowRadius(self: AreaEffectCloud): float32 {.impl: "areaeffectcloud_getShadowRadius".} =
  0

proc setParticleColor(self: AreaEffectCloud, color: var Color) {.impl: "areaeffectcloud_setParticleColor".} =
  self.entityData.setInt(8, color.toARGB())

proc setAffectOwner(self: AreaEffectCloud, affectOwner: bool) {.impl: "areaeffectcloud_setAffectOwner".} =
  self.affectOwner = affectOwner

proc applyParticleColor(self: AreaEffectCloud, particle: Particle) {.impl: "areaeffectcloud_applyParticleColor".} =
  if particle == nil:
    return
  let potionId = self.entityData.getShort(0x25)
  if potionId == 0:
    return
  var effects: seq[MobEffectInstance]
  if self.mobEffects.len == 0:
    let potion = Potion.getPotion(int32(potionId))
    var effect = potion[].getMobEffect()[]
    let shortened = effect.getDuration() div 8
    effect.setDuration(if 0 < shortened: shortened else: 1)
    effects.add(effect)
  else:
    effects = self.mobEffects
  particle.color = MobEffectInstance.getColorValue(effects)

proc destruct(self: AreaEffectCloud) {.impl: "areaeffectcloud_destruct".} =
  Entity_destruct(self)
