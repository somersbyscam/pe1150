import api

proc nextFloat(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

template mSinAt(idx: int32): float32 =
  Math.mSin[idx and 0xffff]

proc construct(self: Wolf, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "wolf_construct".} =
  construct(Animal(self), definitions, identifier)
  self.unkf4 = 0xb
  self.shakeAnimO = 0
  self.shakeAnim = 0
  self.interestedAngleO = 0
  self.interestedAngle = 0
  self.wet = false
  self.shaking = false
  self.unke78 = 1.2'f32

proc addRider(self: Wolf, rider: Entity) {.impl: "wolf_addRider".} =
  Entity_addRider(self, rider)
  discard self.isTame()

proc newServerAiStep(self: Wolf) {.impl: "wolf_newServerAiStep".} =
  Mob_newServerAiStep(self)
  if self.wet and not self.shaking:
    if self.getNavigation() != nil and self.getNavigation().isDone() and self.onGround:
      self.shaking = true
      self.shakeAnim = 0
      self.shakeAnimO = 0
      self.getLevel().broadcastEntityEvent(self, EntityEvent(8), 0)

proc normalTick(self: Wolf) {.impl: "wolf_normalTick".} =
  Mob_normalTick(self)
  self.interestedAngleO = self.interestedAngle
  if self.getStatusFlag(EntityFlags(0x19)):
    self.interestedAngle = (1.0'f32 - self.interestedAngle) * 0.4000000059604645'f32 + self.interestedAngle
  else:
    self.interestedAngle = self.interestedAngle * 0.6000000238418579'f32
  if self.getStatusFlag(EntityFlags(0x19)):
    self.unkd18 = 10
  if not self.isInWaterOrRain():
    if self.shaking:
      var f = self.shakeAnim
      if zfEq(f, 0.0'f32):
        self.playSound(LevelSoundEvent(0x20), self.getAttachPos(EntityLocation(1)), -1)
        f = self.shakeAnim
      self.shakeAnimO = f
      let next = 0.05000000074505806'f32 + f
      self.shakeAnim = next
      if f >= 2.0'f32:
        self.wet = false
        self.shaking = false
        self.shakeAnimO = 0
        self.shakeAnim = 0
      elif next > 0.4000000059604645'f32:
        var n = ftoi(mSinAt(ftoi((f + -0.3499999940395355'f32) * Math.PI * Math.mSinScale)) * 7.0'f32)
        if n > 0:
          let y = self.aabb.min.y + 0.800000011920929'f32
          while true:
            let fx = self.random.nextFloat()
            let w = self.width
            let fz = self.random.nextFloat()
            let w2 = self.width
            let level = self.getLevel()
            let p = Vec3(x: (fx + -1.0'f32 + fx) * 0.5'f32 * w + self.pos.x, y: y,
                         z: (fz + -1.0'f32 + fz) * 0.5'f32 * w2 + self.pos.z)
            discard level.addParticle(ParticleType(0x15), p, self.velocity, 0)
            dec n
            if n == 0:
              break
  else:
    self.wet = true
  if self.isSitting():
    self.avoidSnowBury()

proc isInterested(self: Wolf): bool {.impl: "wolf_isInterested".} =
  self.getStatusFlag(EntityFlags(0x19))

proc avoidSnowBury(self: Wolf) {.impl: "wolf_avoidSnowBury".} =
  let region = self.getRegion()
  let pos = self.getPos()
  let blk = region.getBlock(initBlockPos(pos))
  var bury = blk.isType(Block.mSnow)
  if blk.isType(Block.mTopSnow):
    let full = region.getBlockAndData(initBlockPos(pos))
    let height = TopSnowBlock.dataIDToHeight(full.data)
    let maxHeight = TopSnowBlock.MAX_HEIGHT
    let baby = if self.isBaby(): 1'i32 else: 0'i32
    let y = self.pos.y
    var fl = ftoi(y)
    if y < float32(fl):
      fl = fl -% 1
    bury = ftoi(float32(maxHeight) * (y - float32(fl))) + maxHeight div (baby * 2 + 2) <= height
  if bury:
    let level = region.getLevel2()
    let p = self.getPos()
    level.broadcastDimensionEvent(region, LevelEvent(0x7d1),
      Vec3(x: p.x + 0.5'f32, y: p.y + 0.5'f32, z: 0.5'f32 + p.z), int32(blk.blockId.value), nil)
    discard region.setBlockAndData(initBlockPos(self.getPos()), FullBlock.AIR, 3, nil)
    self.wet = true

proc onBorn(self: Wolf, father: Mob, mother: Mob) {.impl: "wolf_onBorn".} =
  if mother.getEntityTypeId() == 0x530e and self.getPlayerOwner() != nil:
    self.setColor(mother.getColor())

proc getHeadRollAngle(self: Wolf, a: float32): float32 {.impl: "wolf_getHeadRollAngle".} =
  Math.PI * 0.15000000596046448'f32 *
    ((self.interestedAngle - self.interestedAngleO) * a + self.interestedAngleO)

proc getBodyRollAngle(self: Wolf, a: float32, offset: float32): float32 {.impl: "wolf_getBodyRollAngle".} =
  let v = (self.shakeAnimO + offset + (self.shakeAnim - self.shakeAnimO) * a) * 0.5555555820465088'f32
  var f = 0.0'f32
  if v >= 0.0'f32:
    f = v
    if v > 1.0'f32:
      f = 1.0'f32
  f = f * Math.PI
  Math.PI * 0.15000000596046448'f32 * mSinAt(ftoi(Math.mSinScale * f)) *
    mSinAt(ftoi(f * 11.0'f32 * Math.mSinScale))

proc getTailAngle(self: Wolf, a: float32): float32 {.impl: "wolf_getTailAngle".} =
  if self.isAngry():
    return Math.PI * 0.49000000953674316'f32
  if self.isTame():
    let health = self.getMutableAttribute(SharedAttributes.HEALTH)
    if health != nil:
      let def = health.getDefaultValue(2)
      let cur = health.getCurrentValue()
      return ((cur - def) * 0.019999999552965164'f32 + 0.550000011920929'f32) * Math.PI
  Math.PI * 0.20000000298023224'f32

proc getWetShade(self: Wolf, a: float32): float32 {.impl: "wolf_getWetShade".} =
  ((self.shakeAnim - self.shakeAnimO) * a + self.shakeAnimO) * 0.125'f32 + 0.75'f32

proc isWet(self: Wolf): bool {.impl: "wolf_isWet".} =
  self.wet

proc setSitting(self: Wolf, sitting: bool) {.impl: "wolf_setSitting".} =
  Entity_setSitting(self, sitting)

proc onTame(self: Wolf) {.impl: "wolf_onTame".} =
  discard

proc setWet(self: Wolf, wet: bool) {.impl: "wolf_setWet".} =
  self.wet = wet

proc setInterested(self: Wolf, interested: bool) {.impl: "wolf_setInterested".} =
  self.setStatusFlag(EntityFlags(0x19), interested)

proc handleEntityEvent(self: Wolf, event: EntityEvent, data: int32) {.impl: "wolf_handleEntityEvent".} =
  if int32(event) == 8:
    self.shaking = true
    self.shakeAnim = 0
    self.shakeAnimO = 0
  else:
    Mob_handleEntityEvent(self, event, data)

proc getEntityTypeId(self: Wolf): int32 {.impl: "wolf_getEntityTypeId".} =
  0x530e

proc isAlliedTo(self: Wolf, other: Mob): bool {.impl: "wolf_isAlliedTo".} =
  if not other.hasCategory(EntityCategory(1)):
    return other.isTame()
  let id = other.getUniqueID()
  self.getOwnerId().id == id.id

proc hurtImpl(self: Wolf, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "wolf_hurtImpl".} =
  var player: Entity = nil
  if source.isEntitySource() and source.getEntity().hasCategory(EntityCategory(1)):
    player = source.getEntity()
  discard source.getCause()
  result = Animal_hurtImpl(self, source, damage, knock, ignite)
  if player != nil and result and not self.isTame():
    if self.getAngryComponent() != nil:
      self.getAngryComponent()[].restartTimer()
    return true
  let tame = self.isTame()
  if player != nil and tame:
    let id = player.getUniqueID()
    if self.getOwnerId().id == id.id:
      self.setLastHurtByPlayer(nil)
  result = false

proc setOwner(self: Wolf, owner: EntityUniqueID) {.impl: "wolf_setOwner".} =
  Entity_setOwner(self, owner)

proc isHurt(self: Wolf): bool {.impl: "wolf_isHurt".} =
  let health = self.attributes[].getInstance(SharedAttributes.HEALTH)
  if health.getAttribute() == nil:
    return false
  let cur = health.getCurrentValue()
  let def = health.getDefaultValue(2)
  not (cur >= def)

proc doHurtTarget(self: Wolf, target: Entity): bool {.impl: "wolf_doHurtTarget".} =
  let damage = self.getAttribute(SharedAttributes.ATTACK_DAMAGE).getCurrentValue()
  target.hurt(newEntityDamageByEntitySource(self, EntityDamageCause(2)), ftoi(damage), true, false)

proc shouldDespawn(self: Wolf): bool {.impl: "wolf_shouldDespawn".} =
  if self.isTame():
    return false
  Mob_shouldDespawn(self)

proc destruct(self: Wolf) {.impl: "wolf_destruct".} =
  Mob_destruct(self)
