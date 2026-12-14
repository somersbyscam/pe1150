import api
import game/entity/entitytypes
import game/mobs/gamemobsutil

proc construct(self: Horse, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "horse_construct".} =
  construct(Animal(self), definitions, identifier)
  self.unkf98 = ""
  self.unkf9c = ""
  self.unkfa0 = ""
  self.unkfa4 = ""
  self.hasReproduced = false
  self.eatAnim = 0
  self.eatAnimO = 0
  self.standAnim = 0
  self.standAnimO = 0
  self.mouthAnim = 0
  self.mouthAnimO = 0
  self.unkfc4 = 0
  self.mouthCounter = 0
  self.standCounter = 0
  self.unkfd0 = 0
  self.unkfd4 = 0
  self.tailCounter = 0
  self.unkf4 = 0x37
  self.registerAttributes()
  self.defineData(0x10, 0'i32)
  self.defineData(0x13, 0'i8)
  self.defineData(0x19, 0'i32)
  case int32(GlobalScope.entityTypeFromString(identifier.getCanonicalName()))
  of 0x205317: self.setType(0)
  of 0x205318: self.setType(1)
  of 0x205319: self.setType(2)
  of 0x215b1b: self.setType(3)
  of 0x215b1a: self.setType(4)
  else: self.setType(-1)
  self.unke78 = 1.7999999523162842'f32

proc destruct(self: Horse) {.impl: "horse_destruct".} =
  Mob_destruct(self)

proc getEntityTypeId(self: Horse): int32 {.impl: "horse_getEntityTypeId".} =
  case self.getType()
  of 1: 0x205318
  of 2: 0x205319
  of 3: 0x215b1b
  of 4: 0x215b1a
  else: 0x205317

proc setType(self: Horse, horseType: int32) {.impl: "horse_setType".} =
  self.setData(0x13, cast[int8](horseType))

proc getType(self: Horse): int32 {.impl: "horse_getType".} =
  int32(self.entityData.getInt8(0x13))

proc getHorseFlag(self: Horse, flag: HorseFlags): bool {.impl: "horse_getHorseFlag".} =
  (int32(flag) and self.entityData.getInt(0x10)) != 0

proc setHorseFlag(self: Horse, flag: HorseFlags, value: bool) {.impl: "horse_setHorseFlag".} =
  var flags = self.entityData.getInt(0x10)
  if value:
    flags = flags or int32(flag)
  else:
    flags = flags and not int32(flag)
  self.setData(0x10, flags)

proc isAdult(self: Horse): bool {.impl: "horse_isAdult".} =
  not self.isBaby()

proc isEating(self: Horse): bool {.impl: "horse_isEating".} =
  (self.entityData.getInt(0x10) and 0x20) != 0

proc isBred(self: Horse): bool {.impl: "horse_isBred".} =
  (self.entityData.getInt(0x10) and 0x10) != 0

proc getHasReproduced(self: Horse): bool {.impl: "horse_getHasReproduced".} =
  self.hasReproduced

proc setBred(self: Horse, bred: bool) {.impl: "horse_setBred".} =
  self.setHorseFlag(HorseFlags(0x10), bred)

proc setReproduced(self: Horse, reproduced: bool) {.impl: "horse_setReproduced".} =
  self.hasReproduced = reproduced

proc hurtImpl(self: Horse, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "horse_hurtImpl".} =
  result = Animal_hurtImpl(self, source, damage, knock, ignite)
  if result:
    self.openMouth()

proc openMouth(self: Horse) {.impl: "horse_openMouth".} =
  if not self.getRegion().getLevel2().isClientSide():
    self.mouthCounter = 1
    self.setData(0x10, self.entityData.getInt(0x10) or 0x80)

proc getArmorValue(self: Horse): int32 {.impl: "horse_getArmorValue".} =
  let slot = self.getArmor(ArmorSlot(1))
  if not slot[].valid or slot[].item == nil or slot[].isNull():
    return 0
  HorseArmorItem(self.getArmor(ArmorSlot(1))[].item).getArmorValue()

proc isPushable(self: Horse): bool {.impl: "horse_isPushable".} =
  if self.riders.len != 0:
    return self.riders[0] == nil
  true

proc checkSpawningBiome(self: Horse): bool {.impl: "horse_checkSpawningBiome".} =
  true

proc feed(self: Horse, amount: int32) {.impl: "horse_feed".} =
  let packet = EntityEventPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), eventId: 0x39'u8, data: amount)
  self.getLevel().getPacketSender().send(packet)
  self.openMouth()

proc checkFallDamage(self: Horse, distance: float32, onGround: bool) {.impl: "horse_checkFallDamage".} =
  var local = false
  var playerRider = false
  if self.riders.len != 0 and self.riders[0] != nil and self.riders[0].hasCategory(EntityCategory(1)):
    local = Player(self.riders[0].get).isLocalPlayer()
    playerRider = true
  let client = self.getLevel().isClientSide()
  if not local and (playerRider or client):
    self.fallDistance = 0
  else:
    Entity_checkFallDamage(self, distance, onGround)

proc causeFallDamage(self: Horse, distance: float32) {.impl: "horse_causeFallDamage".} =
  if not (1.0'f32 >= distance):
    self.playSynchronizedSound(LevelSoundEvent(0x22), self.getAttachPos(EntityLocation(0)), -1, false)
  let amount = distance * 0.5'f32 + -3.0'f32
  if 0.0'f32 < amount:
    let scaled = amount * self.getAttribute(SharedAttributes.FALL_DAMAGE).getCurrentValue()
    var damage = ftoi(scaled)
    damage = damage +% int32(zfNe(float32(damage), scaled))
    if damage > 0:
      if self.getLevel().isClientSide():
        let packet = EntityFallPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), fallDistance: distance,
          inVoid: false)
        self.getLevel().getPacketSender().send(packet)
      discard self.hurt(newEntityDamageSource(EntityDamageCause(5)), damage, true, false)
      if self.riders.len != 0 and self.riders[0] != nil:
        discard self.riders[0].hurt(newEntityDamageSource(EntityDamageCause(5)), damage, true, false)
      let p = self.getPos()
      let below = initBlockPos(p.x, (p.y + -0.20000000298023224'f32) - self.yRotA, p.z)
      let blk = self.getRegion().getBlock(below)
      if not blk.getMaterial().isType(MaterialType(0)):
        self.playSynchronizedSound(LevelSoundEvent(8), self.getAttachPos(EntityLocation(0)),
          int32(blk.blockId.value), false)

proc handleFallDistanceOnServer(self: Horse, distance: float32, a1: bool) {.impl: "horse_handleFallDistanceOnServer".} =
  if not (1.0'f32 >= distance):
    self.playSynchronizedSound(LevelSoundEvent(0x22), self.getAttachPos(EntityLocation(0)), -1, false)
  let amount = distance * 0.5'f32 + -3.0'f32
  if 0.0'f32 < amount:
    var damage = ftoi(amount)
    damage = damage +% int32(zfNe(float32(damage), amount))
    if damage > 0:
      discard self.hurt(newEntityDamageSource(EntityDamageCause(5)), damage, true, false)
      if self.riders.len != 0 and self.riders[0] != nil:
        discard self.riders[0].hurt(newEntityDamageSource(EntityDamageCause(5)), damage, true, false)
      let p = self.getPos()
      let below = initBlockPos(p.x, (p.y + -0.20000000298023224'f32) - self.yRotA, p.z)
      let blk = self.getRegion().getBlock(below)
      if not blk.getMaterial().isType(MaterialType(0)):
        self.playSynchronizedSound(LevelSoundEvent(8), self.getAttachPos(EntityLocation(0)), int32(blk.blockId.value), false)

proc getInventorySize(self: Horse): int32 {.impl: "horse_getInventorySize".} =
  let equip = self.getEquipSlots()
  let chest = self.getChestSlots()
  chest + equip

proc getEquipSlots(self: Horse): int32 {.impl: "horse_getEquipSlots".} =
  int32(self.canWearArmor()) + 1

proc getChestSlots(self: Horse): int32 {.impl: "horse_getChestSlots".} =
  if self.isChested() and self.containerComponent != nil:
    let base = self.entityData.getInt(0x2e)
    let perStrength = self.entityData.getInt(0x2f)
    return self.getStrength() * perStrength + base
  0

proc createInventory(self: Horse) {.impl: "horse_createInventory".} =
  discard

proc checkSpawnRules(self: Horse, fromSpawner: bool): bool {.impl: "horse_checkSpawnRules".} =
  if fromSpawner or self.checkSpawningBiome():
    return Mob_checkSpawnRules(self, fromSpawner)
  false

proc getClosestMommy(self: Horse, baby: Entity, range: float32): Entity {.impl: "horse_getClosestMommy".} =
  let region = self.getRegion()
  let area = baby.aabb.grow(Vec3(x: range, y: range, z: range))
  var best = 3.4028234663852886e+38'f32
  var found: Entity = nil
  for other in region.getEntities(baby, area)[]:
    if EntityClassTree.isTypeInstanceOf(EntityType(other.getEntityTypeId()), EntityType(0x205300)):
      let dist = other.distanceToSqr(baby.getPos())
      if not (dist >= best):
        found = other
      best = minss(best, dist)
  found

proc getMadSound(self: Horse): string {.impl: "horse_getMadSound".} =
  self.openMouth()
  self.setStanding(true)
  let horseType = self.getType()
  if horseType == 3 or horseType == 4:
    return ""
  if horseType == 1 or horseType == 2:
    return "mob.horse.donkey.angry"
  "mob.horse.angry"

proc playStepSound(self: Horse, pos: BlockPos, blockId: int32) {.impl: "horse_playStepSound".} =
  if self.getRegion().getBlock(pos).getMaterial().isLiquid():
    return
  let above = BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)
  var data = blockId
  if self.getRegion().getBlockID(above) == Block.mTopSnow.blockId:
    data = int32(Block.mTopSnow.blockId.value)
  let horseType = self.getType()
  var ridden = false
  var galloped = false
  if self.riders.len != 0:
    ridden = self.riders[0] != nil
    if uint32(horseType) - 1'u32 > 1'u32 and ridden:
      self.unkfd4 = self.unkfd4 +% 1
      let count = self.unkfd4
      if count < 6:
        self.playSound(LevelSoundEvent(6), self.getAttachPos(EntityLocation(0)), data)
      elif count mod 3 == 0:
        self.playSound(LevelSoundEvent(7), self.getAttachPos(EntityLocation(0)), data)
      galloped = true
  if not galloped:
    self.playSound(LevelSoundEvent(2), self.getAttachPos(EntityLocation(0)), data)
  if horseType == 0 and ridden:
    let count = self.unkfd4
    if 5 < count and count mod 3 == 0:
      if self.random.genrand_int32() mod 10 == 0:
        self.playSound(LevelSoundEvent(0xc), self.getAttachPos(EntityLocation(3)), -1)

proc getAmbientSoundPostponeTicks(self: Horse): int32 {.impl: "horse_getAmbientSoundPostponeTicks".} =
  400

proc openContainerComponent(self: Horse, player: Player) {.impl: "horse_openContainerComponent".} =
  if not self.getLevel().isClientSide() and self.containerComponent != nil:
    player.openHorseInventory(self.getUniqueID())

proc doPlayerRide(self: Horse, player: Player) {.impl: "horse_doPlayerRide".} =
  discard

proc isAmuletHorse(self: Horse): bool {.impl: "horse_isAmuletHorse".} =
  self.getType() == 4

proc canWearArmor(self: Horse): bool {.impl: "horse_canWearArmor".} =
  self.getType() == 0

proc isImmobile(self: Horse): bool {.impl: "horse_isImmobile".} =
  if self.isEating():
    return true
  if not self.isStanding():
    return false
  if not self.playerJumpPending:
    return not self.isJumping()
  false

proc isUndead(self: Horse): bool {.impl: "horse_isUndead".} =
  let t = self.getType()
  t == 3 or t == 4

proc isSterile(self: Horse): bool {.impl: "horse_isSterile".} =
  self.isUndead() or self.getType() == 2

proc moveTail(self: Horse) {.impl: "horse_moveTail".} =
  self.tailCounter = 1

proc nameYOffset(self: Horse): int32 {.impl: "horse_nameYOffset".} =
  if self.isAdult():
    return -0x50
  ftoi(self.entityData.getFloat(0x27) * -80.0'f32 + -5.0'f32)

proc die(self: Horse, source: EntityDamageSource) {.impl: "horse_die".} =
  self.openMouth()
  Mob_die(self, source)

proc aiStep(self: Horse) {.impl: "horse_aiStep".} =
  if self.random.genrand_int32() mod 200 == 0:
    self.tailCounter = 1
  Mob_aiStep(self)
  if self.getRegion().getLevel2().isClientSide():
    return
  if self.random.genrand_int32() mod 900 == 0 and self.deathTime == 0:
    self.actuallyHeal(1)
  if not self.isEating() and (self.riders.len == 0 or self.riders[0] == nil) and
      self.random.genrand_int32() mod 300 == 0:
    let here = initBlockPos(self.getPos())
    if self.getRegion().getBlock(BlockPos(x: here.x, y: here.y -% 1, z: here.z)).isType(Block.mGrass):
      self.setEating(true)
  var stop = true
  var check = not self.isEating()
  if not check:
    let ticks = self.unkfc4
    self.unkfc4 = ticks +% 1
    check = ticks < 0x32
  if check:
    if self.getNavigation() == nil or self.getNavigation().isDone():
      stop = false
  if stop:
    self.unkfc4 = 0
    self.setEating(false)
  self.setData(0x19, self.getAge())

proc normalTick(self: Horse) {.impl: "horse_normalTick".} =
  Mob_normalTick(self)
  let mouth = self.mouthCounter
  if 0 < mouth:
    self.mouthCounter = mouth + 1
    if 0x1d < mouth:
      self.mouthCounter = 0
      self.setData(0x10, self.entityData.getInt(0x10) and not 0x80'i32)
  if not self.getRegion().getLevel2().isClientSide():
    let stand = self.standCounter
    if 0 < stand:
      self.standCounter = stand + 1
      if 0x13 < stand:
        self.standCounter = 0
        self.setStanding(false)
  let tail = self.tailCounter
  if 0 < tail:
    self.tailCounter = if 7 < tail: 0'i32 else: tail + 1
  let other = self.unkfd0
  if 0 < other:
    self.unkfd0 = if 299 < other: 0'i32 else: other + 1
  self.eatAnimO = self.eatAnim
  if not self.isEating():
    self.eatAnim = -0.4000000059604645'f32 * self.eatAnim + -0.05000000074505806'f32 + self.eatAnim
    if not (self.eatAnim >= 0.0'f32):
      self.eatAnim = 0
  else:
    self.eatAnim = self.eatAnim + 0.05000000074505806'f32 + (1.0'f32 - self.eatAnim) * 0.4000000059604645'f32
    if 1.0'f32 < self.eatAnim:
      self.eatAnim = 1.0'f32
  self.standAnimO = self.standAnim
  if not self.isStanding():
    self.playerJumpPending = false
    let v = self.standAnim
    self.standAnim = v + -0.05000000074505806'f32 + (v * v * 0.800000011920929'f32 * v - v) * 0.6000000238418579'f32
    if not (self.standAnim >= 0.0'f32):
      self.standAnim = 0
  else:
    self.eatAnim = 0
    self.eatAnimO = 0
    self.standAnim = self.standAnim + 0.05000000074505806'f32 + (1.0'f32 - self.standAnim) * 0.4000000059604645'f32
    if 1.0'f32 < self.standAnim:
      self.standAnim = 1.0'f32
  self.mouthAnimO = self.mouthAnim
  if cast[int8](uint8(self.entityData.getInt(0x10) and 0xff)) < 0:
    self.mouthAnim = self.mouthAnim + 0.05000000074505806'f32 + (1.0'f32 - self.mouthAnim) * 0.699999988079071'f32
    if 1.0'f32 < self.mouthAnim:
      self.mouthAnim = 1.0'f32
  else:
    self.mouthAnim = -0.699999988079071'f32 * self.mouthAnim + -0.05000000074505806'f32 + self.mouthAnim
    if not (self.mouthAnim >= 0.0'f32):
      self.mouthAnim = 0

proc isReadyForParenting(self: Horse): bool {.impl: "horse_isReadyForParenting".} =
  if self.riders.len != 0 and self.riders[0] != nil:
    return false
  if self.ride != nil:
    return false
  if not self.isTame() or not self.isAdult() or self.isSterile():
    return false
  let health = self.getHealth()
  let maxHealth = self.getMaxHealth()
  maxHealth <= health

proc rideableEntity(self: Horse): bool {.impl: "horse_rideableEntity".} =
  true

proc setEating(self: Horse, eating: bool) {.impl: "horse_setEating".} =
  self.setHorseFlag(HorseFlags(0x20), eating)

proc setStanding(self: Horse, standing: bool) {.impl: "horse_setStanding".} =
  Entity_setStanding(self, standing)
  if not self.getRegion().getLevel2().isClientSide() and standing:
    self.standCounter = 1
  if standing:
    self.setEating(false)

proc onFailedTame(self: Horse) {.impl: "horse_onFailedTame".} =
  self.makeMad()

proc makeMad(self: Horse) {.impl: "horse_makeMad".} =
  self.setStanding(true)
  self.openMouth()
  self.playSynchronizedSound(LevelSoundEvent(0x12), self.getAttachPos(EntityLocation(3)), -1, false)

proc tameWithOwner(self: Horse, player: Player, a1: bool): bool {.impl: "horse_tameWithOwner".} =
  let taming = self.getMountTamingComponent()
  if taming != nil:
    taming[].tameWithOwner(player, a1)
  true

proc travel(self: Horse, strafe: float32, forward: float32) {.impl: "horse_travel".} =
  var rider: Entity = nil
  if self.riders.len != 0 and self.riders[0] != nil:
    let first = self.riders[0]
    if EntityClassTree.isInstanceOf(first, EntityType(0x100)) and self.hasSaddle():
      if self.getLevel().getPrimaryLocalPlayer() == nil or
          self.getLevel().getPrimaryLocalPlayer().getUniqueID().id != self.getControllingPlayer().id:
        Mob_travel(self, 0.0'f32, 0.0'f32)
        return
      let wasOnGround = self.onGround
      Mob_travel(self, strafe, forward)
      if self.onGround:
        if not wasOnGround:
          self.setStanding(false)
        self.playerJumpScale = 0.0'f32
        self.setJumping(false)
      self.sendMotionToServer(false)
      return
    rider = first
  self.footSize = 0.5625'f32
  self.flightSpeed = 0.019999999552965164'f32
  Mob_travel(self, strafe, forward)
  if rider != nil:
    rider.setPreviousPosRot(rider.pos, rider.rot)
    self.positionRider(rider, 0.0'f32)

proc getEatAnim(self: Horse, a: float32): float32 {.impl: "horse_getEatAnim".} =
  (self.eatAnim - self.eatAnimO) * a + self.eatAnimO

proc getStandAnim(self: Horse, a: float32): float32 {.impl: "horse_getStandAnim".} =
  (self.standAnim - self.standAnimO) * a + self.standAnimO

proc getMouthAnim(self: Horse, a: float32): float32 {.impl: "horse_getMouthAnim".} =
  (self.mouthAnim - self.mouthAnimO) * a + self.mouthAnimO

proc useNewAi(self: Horse): bool {.impl: "horse_useNewAi".} =
  true

proc positionRider(self: Horse, rider: Entity, a: float32) {.impl: "horse_positionRider".} =
  Entity_positionRider(self, rider, 0.0'f32)
  if not (0.0'f32 >= self.standAnimO):
    let angle = self.yBodyRot * 0.0055555556900799274'f32 * Math.PI * Math.mSinScale
    let s = Math.mSin[ftoi(angle) and 0xffff]
    let c = Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff]
    let stand = self.getStandAnim(a)
    let side = 0.699999988079071'f32 * stand
    let lift = stand * 0.15000000596046448'f32
    let x = s * side + self.unk9c.x
    let riderPos = rider.getPos()
    let y = lift + riderPos.y
    let z = self.unk9c.z - side * c
    rider.setPos(Vec3(x: x, y: y, z: z))
    if EntityClassTree.isInstanceOf(rider, EntityType(0x100)):
      Mob(rider).yBodyRot = self.yBodyRot

proc getControllingPlayer(self: Horse): EntityUniqueID {.impl: "horse_getControllingPlayer".} =
  if self.isRide() and self.isTame() and self.hasSaddle():
    return self.riders[0].getUniqueID()
  EntityUniqueID(id: -1)

proc generateRandomMaxHealth(self: Horse): float32 {.impl: "horse_generateRandomMaxHealth".} =
  let a = self.random.genrand_int32()
  let b = self.random.genrand_int32()
  float32((a and 7'u32) + 0xf'u32 + b mod 9'u32)

proc generateRandomJumpStrength(self: Horse): float32 {.impl: "horse_generateRandomJumpStrength".} =
  let a = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10)
  let b = self.random.nextFloat()
  let c = self.random.nextFloat()
  (c + a + b) * 0.20000000298023224'f32 + 0.4000000059604645'f32

proc generateRandomSpeed(self: Horse): float32 {.impl: "horse_generateRandomSpeed".} =
  let a = self.random.nextFloat()
  let b = self.random.nextFloat()
  let c = self.random.nextFloat()
  (c + a + b) * 0.07500000298023224'f32 + 0.11249999701976776'f32

proc isHorseArmor(T: typedesc[Horse], item: Item): bool {.impl: "horse_isHorseArmor".} =
  item == Item.mLeatherHorseArmor or item == Item.mIronHorseArmor or item == Item.mGoldHorseArmor or
    item == Item.mDiamondHorseArmor

proc reloadHardcoded(self: Horse, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "horse_reloadHardcoded".} =
  if int32(initMethod) != 3:
    if int32(initMethod) != 2:
      return
    let variant = int32(self.random.genrand_int32() mod 7'u32)
    let mark = int32(self.random.genrand_int32() mod 5'u32)
    self.setVariant(variant)
    self.setMarkVariant(mark)
    return
  var other: Entity = nil
  if params.hasParameter("other"):
    if params.hasParameter("other"):
      other = params.getEntityParameter("other")
  if not params.hasParameter("parent"):
    return
  var parent: Entity = nil
  if params.hasParameter("parent"):
    parent = params.getEntityParameter("parent")
  if other == nil or parent == nil:
    return
  if other.getEntityTypeId() != parent.getEntityTypeId():
    return

  var variant: int32
  let first = self.random.genrand_int32() mod 20'u32
  if first < 18:
    variant = (if first < 9: other else: parent).getVariant()
  else:
    variant = int32(self.random.genrand_int32() mod 7'u32)
  var mark: int32
  let second = self.random.genrand_int32() mod 20'u32
  if second >= 18:
    mark = int32(self.random.genrand_int32() mod 5'u32)
  else:
    mark = (if second < 9: other else: parent).getMarkVariant()
  self.setVariant(variant)
  self.setMarkVariant(mark)

proc getShadowRadius(self: Horse): float32 {.impl: "horse_getShadowRadius".} =
  Entity_getShadowRadius(self) * 0.6000000238418579'f32
