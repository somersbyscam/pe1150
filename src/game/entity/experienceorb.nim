import gamemath
import api
import entitydatautil

proc construct(self: ExperienceOrb, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "experienceorb_construct".} =
  construct(Entity(self), definitions, identifier)
  self.followingPlayer = EntityUniqueID(id: -1)
  self.unkf4 = 0x2e
  self.entityData.defineInt(0xf, 0)

proc floorF(v: float32): int32 =
  let t = ftoi(v)
  if float32(t) > v: t -% 1 else: t

proc nextFloatInline(r: var Random): float32 {.inline.} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc reloadHardcoded(self: ExperienceOrb, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "experienceorb_reloadHardcoded".} =
  if self.initialized:
    return
  if int32(a0) == 2:
    self.rot.y = self.getLevel().getRandom().nextFloatInline() * 360.0'f32
    self.velocity.x = self.getLevel().getRandom().nextFloatInline() * 0.4'f32 + -0.2'f32
    self.velocity.y = self.getLevel().getRandom().nextFloatInline() * 0.4'f32
    self.velocity.z = self.getLevel().getRandom().nextFloatInline() * 0.4'f32 + -0.2'f32
  self.fireImmune = false
  self.health = 5
  self.setSize(0.25'f32, 0.25'f32)
  self.unkcec = 0
  self.unkcf0 = 0
  var other: Entity = nil
  if a1.hasParameter("other"):
    other = a1.getEntityParameter("other")
  if other == nil:
    self.followingPlayer = EntityUniqueID(id: -1)
  else:
    self.followingPlayer = other.getUniqueID()

proc normalTick(self: ExperienceOrb) {.impl: "experienceorb_normalTick".} =
  Entity_normalTick(self)
  let age = self.unkcf0
  self.unkcf0 = age +% 1
  if age >= 0x176f:
    self.remove()
  let region = self.getRegion()
  self.velocity.y = self.velocity.y + -0.03999999910593033'f32
  if region.getMaterial(floorF(self.pos.x), floorF(self.pos.y), floorF(self.pos.z)).isType(MaterialType(6)):
    self.velocity.y = 0.20000000298023224'f32
    var first = self.getLevel().getRandom().nextFloatInline()
    var second = self.getLevel().getRandom().nextFloatInline()
    self.velocity.x = (-second + first) * 0.20000000298023224'f32
    first = self.getLevel().getRandom().nextFloatInline()
    second = self.getLevel().getRandom().nextFloatInline()
    self.velocity.z = (-second + first) * 0.20000000298023224'f32
    self.playSynchronizedSound(LevelSoundEvent(0x1a), self.getAttachPos(EntityLocation(1)), -1, false)
  self.pushOutOfBlocks(self.pos)
  self.move(self.velocity)
  var drag: float32
  var airborne: bool
  if not self.onGround:
    drag = 0.9800000190734863'f32
    airborne = true
  else:
    let below = region.getBlockID(floorF(self.pos.x), floorF(self.aabb.min.y) -% 1, floorF(self.pos.z))
    if below.value == 0:
      drag = 0.5880000591278076'f32
    else:
      drag = Block.mBlocks[below.value].getFriction() * 0.9800000190734863'f32
    airborne = not self.onGround
  self.velocity.x = self.velocity.x * drag
  let oldY = self.velocity.y
  self.velocity.y = 0.9800000190734863'f32 * oldY
  self.velocity.z = drag * self.velocity.z
  if not airborne:
    self.velocity.y = oldY * -0.49000000953674316'f32
  var target = self.getLevel().fetchEntity(self.followingPlayer, false)
  let last = self.unkcec
  let tick = self.tickCount
  let bucket = int32(self.getUniqueID().id mod 100)
  if last < (tick -% 0x14) -% bucket:
    if target == nil or target.distanceToSqr(self.getPos()) > 64.0'f32:
      target = self.getDimension().getNearestPlayer(self, 8.0'f32)
      if target == nil:
        self.followingPlayer = EntityUniqueID(id: -1)
      else:
        self.followingPlayer = target.getUniqueID()
    self.unkcec = self.tickCount
  if target != nil:
    let where = target.getPos()
    let eye = target.getHeadHeight()
    let here = self.getPos()
    let dx = where.x - here.x
    let dy = (where.y + eye) - here.y
    let dz = where.z - here.z
    let pull = Vec3(x: dx * 0.125'f32, y: dy * 0.125'f32, z: 0.125'f32 * dz)
    let len = sqrt(pull.z * pull.z + pull.x * pull.x + pull.y * pull.y)
    if not (len > 0.15000000596046448'f32):
      self.move(pull)
      if target.hasCategory(EntityCategory(1)):
        self.playerTouch(Player(target))
    else:
      let rest = 1.0'f32 - len
      if 0.0'f32 < rest:
        let strength = (1.0'f32 / len) * (rest * rest)
        self.velocity.x = dx * 0.012500000186264515'f32 * strength + self.velocity.x
        self.velocity.y = dy * 0.012500000186264515'f32 * strength + self.velocity.y
        self.velocity.z = dz * 0.012500000186264515'f32 * strength + self.velocity.z
  self.tickCount = self.tickCount +% 1

proc isInvulnerableTo(self: ExperienceOrb, a0: EntityDamageSource): bool {.impl: "experienceorb_isInvulnerableTo".} =
  if int32(a0.getCause()) == 7 or int32(a0.getCause()) == 0xb or int32(a0.getCause()) == 0xd:
    return Entity_isInvulnerableTo(self, a0)
  true

proc hurtImpl(self: ExperienceOrb, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "experienceorb_hurtImpl".} =
  self.markHurt()
  self.health = self.health -% damage
  if self.health < 1:
    self.remove()
  false

proc doWaterSplashEffect(self: ExperienceOrb) {.impl: "experienceorb_doWaterSplashEffect".} =
  discard

proc addAdditionalSaveData(self: ExperienceOrb, a0: CompoundTag) {.impl: "experienceorb_addAdditionalSaveData".} =
  a0.putShort("Age", lo16(self.unkcf0))
  a0.putInt("experience value", self.entityData.getInt(0xf))

proc getValue(self: ExperienceOrb): int32 {.impl: "experienceorb_getValue".} =
  self.entityData.getInt(0xf)

proc readAdditionalSaveData(self: ExperienceOrb, a0: CompoundTag) {.impl: "experienceorb_readAdditionalSaveData".} =
  self.unkcf0 = int32(a0.getShort("Age"))
  self.entityData.setInt(0xf, a0.getInt("experience value"))

proc setValue(self: ExperienceOrb, value: int32) {.impl: "experienceorb_setValue".} =
  self.entityData.setInt(0xf, value)

proc playerTouch(self: ExperienceOrb, player: Player) {.impl: "experienceorb_playerTouch".} =
  let level = player.getLevel()
  if not level.isClientSide():
    if player.isAlive():
      if level.getRandom().genrand_int32() mod 6'u32 == 0:
        self.getLevel().broadcastDimensionEvent(self.getRegion(), LevelEvent(0x41b), self.getPos(), 0, nil)
        self.handleMending(player)
        if 0 < self.entityData.getInt(0xf):
          player.addExperience(self.entityData.getInt(0xf))
        self.remove()

proc sameItem(a: ptr ItemInstance, b: ptr ItemInstance): bool =
  a[].getId() == b[].getId() and
    cast[int16](uint16(a[].getAuxValue() and 0xffff)) == cast[int16](uint16(b[].getAuxValue() and 0xffff))

proc handleMending(self: ExperienceOrb, player: Player) {.impl: "experienceorb_handleMending".} =
  let item = EnchantUtils.getRandomItemWithMending(player)
  if item == nil or item[].isNull() or not item[].isDamaged():
    return
  let orb = self.entityData.getInt(0xf)
  var repair = orb *% 2
  if cast[int16](uint16(item[].getDamageValue() and 0xffff)) <= repair:
    repair = int32(cast[int16](uint16(item[].getDamageValue() and 0xffff)))
  var fixed = initItemInstance(item[])
  self.entityData.setInt(0xf, self.entityData.getInt(0xf) -% repair div 2)
  fixed.setAuxValue(cast[int16](uint16((item[].getDamageValue() - repair) and 0xffff)))
  let selected = player.getSelectedItem()
  if selected[].getId() == item[].getId() and
      cast[int16](uint16(selected[].getAuxValue() and 0xffff)) == cast[int16](uint16(item[].getAuxValue() and 0xffff)):
    player.setSelectedItem(fixed)
  var slot = -1'i32
  for i in 0'i32 ..< 4:
    if sameItem(player.getArmor(ArmorSlot(i)), item):
      slot = i
      break
  if slot >= 0:
    player.setEquippedSlot(ArmorSlot(slot), fixed)
    let packet = newMobArmorEquipmentPacket(player)
    self.getLevel().getPacketSender().send(packet)

proc getEntityTypeId(self: ExperienceOrb): int32 {.impl: "experienceorb_getEntityTypeId".} =
  0x45

proc getIconIndex(self: ExperienceOrb): int32 {.impl: "experienceorb_getIconIndex".} =
  let v = self.entityData.getInt(0xf)
  if v >= 0x9ad: 10
  elif v >= 0x4d5: 9
  elif v >= 0x269: 8
  elif v >= 0x133: 7
  elif v >= 0x95: 6
  elif v >= 0x49: 5
  elif v >= 0x25: 4
  elif v >= 0x11: 3
  elif v >= 7: 2
  else: int32(2 < v)

proc truncateExperienceAmount(T: typedesc[ExperienceOrb], amount: int32): int32 {.impl: "experienceorb_truncateExperienceAmount".} =
  if amount >= 0x9ad: 0x9ad
  elif amount >= 0x4d5: 0x4d5
  elif amount >= 0x269: 0x269
  elif amount >= 0x133: 0x133
  elif amount >= 0x95: 0x95
  elif amount >= 0x49: 0x49
  elif amount >= 0x25: 0x25
  elif amount >= 0x11: 0x11
  elif amount >= 7: 7
  else: int32(2 < amount) * 2 + 1

proc getShadowRadius(self: ExperienceOrb): float32 {.impl: "experienceorb_getShadowRadius".} =
  0

proc spawnOrbs(T: typedesc[ExperienceOrb], region: BlockSource, pos: Vec3, minAmount: int32, maxAmount: int32, dropType: ExperienceOrbDropType, owner: Player) {.impl: "experienceorb_spawnOrbs".} =
  let level = region.getLevel2()
  let span = cast[uint32](maxAmount -% minAmount)
  var offset = 0'u32
  if span != 0:
    offset = level.getRandom().genrand_int32() mod span
  ExperienceOrb.spawnOrbs(region, pos, cast[int32](offset + cast[uint32](minAmount)), dropType, owner)

proc spawnOrbs(T: typedesc[ExperienceOrb], region: BlockSource, pos: Vec3, amount: int32, dropType: ExperienceOrbDropType, owner: Player) {.impl: "experienceorb_spawnOrbsV2".} =
  let level = region.getLevel2()
  var left = amount
  case int32(dropType)
  of 3:
    let keep = level.getGameRules().getBool("keepinventory")
    if left < 1:
      return
    if keep:
      return
  of 2:
    if not level.getGameRules().getBool("domobloot"):
      return
    if left < 1:
      return
  of 1:
    if not level.getGameRules().getBool("dotiledrops"):
      return
    if left < 1:
      return
  else:
    if left < 1:
      return
  while true:
    let chunk = ExperienceOrb.truncateExperienceAmount(left)
    if not level.isClientSide():
      let e = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(0x45)), nil, pos, Vec2())
      if e != nil:
        e.entityData.setInt(0xf, chunk)
        discard level.addEntity(region, e)
    else:
      owner.spawnExperienceOrb(pos, chunk)
    left = left -% chunk
    if left <= 0:
      break

proc durabilityToXP(self: ExperienceOrb, durability: int32): int32 {.impl: "experienceorb_durabilityToXP".} =
  durability div 2

proc xpToDurability(self: ExperienceOrb, xp: int32): int32 {.impl: "experienceorb_xpToDurability".} =
  xp *% 2

proc playStepSound(self: ExperienceOrb, a0: BlockPos, a1: int32) {.impl: "experienceorb_playStepSound".} =
  discard

proc destruct(self: ExperienceOrb) {.impl: "experienceorb_destruct".} =
  Entity_destruct(self)
