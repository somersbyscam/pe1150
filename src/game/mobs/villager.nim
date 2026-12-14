import api

proc nextFloat(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc construct(self: Villager, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "villager_construct".} =
  construct(Mob(self), definitions, identifier)
  self.villageUpdateInterval = 0
  self.unkf98 = 0
  self.chasing = false
  self.willingToBreed = false
  self.unkf4 = 0xe
  self.categories = self.categories or 0x1000
  self.setPersistent()
  self.unke78 = 1.8'f32

proc reloadHardcoded(self: Villager, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "villager_reloadHardcoded".} =
  if not self.initialized:
    self.setPersistent()
    let villages = self.getRegion().getLevel2().getVillages()
    self.village = weak(villages.fetchVillagersVillage(self.getUniqueID()))

proc reloadComponents(self: Villager, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "villager_reloadComponents".} =
  Entity_reloadComponents(self, initMethod, params)

proc useNewAi(self: Villager): bool {.impl: "villager_useNewAi".} =
  true

proc serverAiMobStep(self: Villager) {.impl: "villager_serverAiMobStep".} =
  discard

proc newServerAiStep(self: Villager) {.impl: "villager_newServerAiStep".} =
  let ticks = self.villageUpdateInterval
  self.villageUpdateInterval = ticks -% 1
  if ticks <= 1 and int32(self.dimensionId) == 0:
    let villages = self.getRegion().getLevel2().getVillages()
    let spot = initBlockPos(self.pos)
    villages.submitFindDoorQuery(spot)
    self.villageUpdateInterval = cast[int32](self.random.genrand_int32() mod 50 + 70)
    let found = villages.fetchClosestVillage2D(spot, Villages.MAX_DOOR_DIST)
    if found == nil:
      if self.village.expired:
        self.clearRestriction()
    else:
      let old = if self.village.expired: nil else: self.village.lock()
      if old != found:
        if old != nil:
          old.removeVillager(self.getUniqueID())
        self.village = weak(found)
        found.addVillager(self.getUniqueID())
        if self.rewardPlayersInVillage:
          self.rewardPlayersInVillage = false
          found.rewardAllPlayers(5)
      let center = found.getCenter()
      let scaled = float32(found.getRadius()) * 0.6000000238418579'f32
      var whole = ftoi(scaled)
      if float32(whole) > scaled:
        whole = whole -% 1
      self.restrictTo(center, float32(whole))
  Mob_newServerAiStep(self)

proc addAdditionalSaveData(self: Villager, tag: CompoundTag) {.impl: "villager_addAdditionalSaveData".} =
  Mob_addAdditionalSaveData(self, tag)
  tag.putBoolean("Willing", self.willingToBreed)

proc readAdditionalSaveData(self: Villager, tag: CompoundTag) {.impl: "villager_readAdditionalSaveData".} =
  Mob_readAdditionalSaveData(self, tag)
  self.willingToBreed = tag.getBoolean("Willing")

proc getEntityTypeId(self: Villager): int32 {.impl: "villager_getEntityTypeId".} =
  0x30f

proc die(self: Villager, source: EntityDamageSource) {.impl: "villager_die".} =
  let attacker = source.getEntity()
  if not self.village.expired:
    let village = self.village.lock()
    var resetTimer = false
    if attacker == nil:
      if self.getDimension().getNearestPlayer(self, 16.0'f32) != nil:
        resetTimer = true
    elif attacker.hasCategory(EntityCategory(1)):
      discard village.modifyStanding(attacker.getUniqueID(), -2)
    elif attacker.hasCategory(EntityCategory(4)):
      resetTimer = true
    if resetTimer:
      village.resetNoBreedTimer()
  Mob_die(self, source)

proc remove(self: Villager) {.impl: "villager_remove".} =
  if not self.village.expired:
    self.village.lock().removeVillager(self.getUniqueID())
  Entity_remove(self)

proc setChasing(self: Villager, chasing: bool) {.impl: "villager_setChasing".} =
  self.chasing = chasing

proc isChasing(self: Villager): bool {.impl: "villager_isChasing".} =
  self.chasing

proc setLastHurtByMob(self: Villager, mob: Mob) {.impl: "villager_setLastHurtByMob".} =
  Mob_setLastHurtByMob(self, mob)
  if mob != nil and not self.village.expired:
    let village = self.village.lock()
    village.addAggressor(mob)
    if mob.hasCategory(EntityCategory(1)):
      let baby = self.isBaby()

      discard village.modifyStanding(mob.getUniqueID(), if baby: -3 else: -1)
      if self.isAlive():
        self.getLevel().broadcastEntityEvent(self, EntityEvent(0x16), 0)

proc isWillingToBreed(self: Villager, checkFood: bool): bool {.impl: "villager_isWillingToBreed".} =
  result = self.willingToBreed
  if not result and checkFood:
    result = self.getBreedingStackIndex() > -1

proc getBreedingStackIndex(self: Villager): int32 {.impl: "villager_getBreedingStackIndex".} =
  let comp = self.getContainerComponent()
  if comp != nil and comp.container != nil:
    let container = comp.container
    var i = 0'i32
    while i < container.getContainerSize():
      let item = initItemInstance(container.getItem(i))
      if item.valid and item.item != nil and not item.isNull():
        if (item.item == Item.mBread and item.count >= 3) or
            (item.item == Item.mCarrot and item.count >= 12) or
            (item.item == Item.mPotato and item.count >= 12) or
            (item.item == Item.mBeetroot and item.count >= 12):
          return i
      inc i
  -1

proc setWillingToBreed(self: Villager, willing: bool) {.impl: "villager_setWillingToBreed".} =
  self.willingToBreed = willing
  if self.tradeableComponent != nil:
    self.tradeableComponent.willing = willing

proc consumeLoveFood(self: Villager) {.impl: "villager_consumeLoveFood".} =
  let index = self.getBreedingStackIndex()
  let comp = self.getContainerComponent()
  if index > -1 and comp != nil and comp.container != nil:
    let container = comp.container
    var item = initItemInstance(container.getItem(index))
    if item.valid and item.item != nil:
      if not item.isNull():
        if item.item == Item.mBread:
          item.add(-3)
        elif item.item == Item.mCarrot or item.item == Item.mPotato or item.item == Item.mBeetroot:
          item.add(-12)
        container.setItem(index, item)

proc getEyeHeight(self: Villager): float32 {.impl: "villager_getEyeHeight".} =
  if self.isBaby(): 0.81'f32 else: 1.62'f32

proc setEquippedSlot(self: Villager, slot: ArmorSlot, itemId: int32, aux: int32) {.impl: "villager_setEquippedSlot".} =
  self.setEquippedSlot(slot, initItemInstance(itemId, 1, aux))

proc setEquippedSlot(self: Villager, slot: ArmorSlot, item: ItemInstance) {.impl: "villager_setEquippedSlotV2".} =
  discard self.armor[int(slot)].assign(item)

proc getRecipeChance(self: Villager, chance: float32): float32 {.impl: "villager_getRecipeChance".} =
  let f = self.unkf98 + chance
  if 9.0'f32 < f: 1.8'f32 - f else: f

proc handleEntityEvent(self: Villager, event: EntityEvent, data: int32) {.impl: "villager_handleEntityEvent".} =
  Mob_handleEntityEvent(self, event, data)

proc addParticlesAroundSelf(self: Villager, particle: ParticleType) {.impl: "villager_addParticlesAroundSelf".} =
  for i in 0 ..< 5:
    let x = self.pos.x
    let jx = self.random.nextFloat()
    let w = self.width
    let y = self.pos.y
    let jy = self.random.nextFloat()
    let h = self.height
    let z = self.pos.z
    let jz = self.random.nextFloat()
    let w2 = self.width
    let g = self.random.nextGaussianVec3()
    let pos = Vec3(x: (x - w) + (jx + jx) * w, y: jy * h + (y + 1.0'f32), z: (z - w2) + (jz + jz) * w2)
    let vel = Vec3(x: g.x * 0.02'f32, y: g.y * 0.02'f32, z: g.z * 0.02'f32)
    discard self.getLevel().addParticle(particle, pos, vel, 0)

proc setRewardPlayersInVillage(self: Villager) {.impl: "villager_setRewardPlayersInVillage".} =
  self.rewardPlayersInVillage = true

proc wantsItem(self: Villager, item: Item): bool {.impl: "villager_wantsItem".} =
  item == Item.mBread or item == Item.mPotato or item == Item.mCarrot or item == Item.mWheat or
    item == Item.mSeeds_wheat or item == Item.mBeetroot or item == Item.mSeeds_beetroot

proc stopGoals(self: Villager) {.impl: "villager_stopGoals".} =
  self.goalSelector.stopGoals()

proc buildDebugInfo(self: Villager, text: var string) {.impl: "villager_buildDebugInfo".} =
  var goals = ""
  self.goalSelector.buildDebugInfo(goals)
  if goals.len != 0:
    text.add " : "
    text.add goals
  if self.village.expired:
    text.add " Village: None "
  else:
    let center = self.village.lock().getCenter()
    text.add Util.format(" Village: %d %d %d ", [fmtArg(center.x), fmtArg(center.y), fmtArg(center.z)])
  var speed = Util.format(" %.2f", [fmtArg(self.getSpeed())])
  speed.add "\n"
  text.add speed
  if self.containerComponent != nil:
    let count = self.containerComponent.container.getContainerSize()
    if count != 0:
      var slot = 0'i32
      while true:
        let item = addr self.containerComponent.container.getItem(slot)
        if not item[].isNull():
          text.add Util.format(" %s : %d\n", [fmtArg(item.item.name), fmtArg(int32(item.count))])
        slot = slot + 1
        if slot == count:
          break
  Mob_buildDebugInfo(self, text)

proc onLightningHit(self: Villager) {.impl: "villager_onLightningHit".} =
  if not self.isBaby():
    self.playSynchronizedSound(LevelSoundEvent(0xf), self.getAttachPos(EntityLocation(3)), -1, false)

proc destruct(self: Villager) {.impl: "villager_destruct".} =
  Mob_destruct(self)
