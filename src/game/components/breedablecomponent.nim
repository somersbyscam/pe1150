import api
import game/achievements/progress
import game/components/componentstypes

proc rand01(rng: var Random): float32 {.inline.} =
  float32(float64(rng.genrand_int32()) * 2.3283064365386963e-10)

proc construct(self: BreedableComponent, mob: Mob) {.impl: "breedablecomponent_construct".} =
  self.mob = mob
  self.loveTicks = 0
  self.breedCooldown = 0
  self.breedCooldownTime = 0
  self.inheritTamed = true
  self.loveCause = EntityUniqueID(id: 0)
  self.description = mob.description.breedable

proc destruct(self: BreedableComponent) {.impl: "breedablecomponent_destruct".} = discard

proc initFromDefinition(self: BreedableComponent) {.impl: "breedablecomponent_initFromDefinition".} =
  let desc = self.mob.description.breedable
  self.inheritTamed = desc.inheritTamed
  self.breedCooldownTime = truncInt32(desc.breedCooldown * 20'f32)

proc tick(self: BreedableComponent) {.impl: "breedablecomponent_tick".} =
  var inLove = false
  if self.mob.getAge() == 0:
    inLove = self.loveTicks >= 1
  else:
    self.loveTicks = 0
    self.breedCooldown = self.breedCooldownTime
  if not inLove:
    if self.mob.getRegion().getLevel2().isClientSide():
      if self.mob.getStatusFlag(EntityFlags(7)) and self.loveTicks == 0:
        self.setInLove(nil)
        inLove = true
      else:
        self.loveTicks = 0
        self.breedCooldown = self.breedCooldownTime
  if inLove:
    let ticks = self.loveTicks - 1
    self.loveTicks = ticks
    if (ticks and 0xf) == 0:
      self.mob.getLevel().broadcastEntityEvent(self.mob, EntityEvent(0x15), 0)
    self.mob.setStatusFlag(EntityFlags(7), true)
  elif not self.mob.getRegion().getLevel2().isClientSide():
    self.mob.setStatusFlag(EntityFlags(7), false)
  if 0 < self.breedCooldown:
    self.loveTicks = 0
    self.mob.setStatusFlag(EntityFlags(7), false)
    self.breedCooldown = self.breedCooldown - 1

proc resetLove(self: BreedableComponent) {.impl: "breedablecomponent_resetLove".} =
  self.loveTicks = 0
  self.breedCooldown = self.breedCooldownTime

proc clientLoveCheck(self: BreedableComponent): bool {.impl: "breedablecomponent_clientLoveCheck".} =
  if self.mob.getRegion().getLevel2().isClientSide():
    if self.mob.getStatusFlag(EntityFlags(7)) and self.loveTicks == 0:
      self.setInLove(nil)
      return true
    self.loveTicks = 0
    self.breedCooldown = self.breedCooldownTime
  false

proc doHurt(self: BreedableComponent, source: EntityDamageSource, damage: int32) {.impl: "breedablecomponent_doHurt".} =
  self.loveTicks = 0
  self.breedCooldown = self.breedCooldownTime

proc getInteraction(self: BreedableComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "breedablecomponent_getInteraction".} =
  let self {.cursor.} = self
  let item = player.getSelectedItem()
  if not item.valid or item.item == nil or item[].isNull():
    return false
  if self.breedCooldown >= 1:
    return false
  if self.description.requireTame and not self.mob.isTame():
    return false
  if unowned(item.item) notin self.description.breedItems:
    return false
  if interaction.shouldCapture():
    interaction.capture(proc () {.closure, raises: [].} =

      var used = initItemInstance(player.getSelectedItem()[])
      let id = used.getId()
      let slot = player.getSupplies().getSelectedSlot()
      player.useItem(used)
      player.setSelectedItem(used)
      player.sendInventorySlot(slot.slot)
      if not self.mob.getRegion().getLevel().isClientSide():
        let packet = newEventPacket(player, Entity(self.mob), MinecraftEventingInteractionType(8))
        player.sendEventPacket(packet)
        self.mob.feed(int32(cast[int16](uint16(cast[uint32](id) and 0xffff'u32))))
        self.setInLove(player)
        self.mob.onLove()
    )
  interaction.setInteractText("action.interact.feed")
  true

proc canMate(self: BreedableComponent, other: Entity): bool {.impl: "breedablecomponent_canMate".} =
  if Entity(self.mob) == other:
    return false
  if self.breedCooldown >= 1:
    return false
  if other.getBreedableComponent() == nil:
    return false
  if other.getBreedableComponent().breedCooldown >= 1:
    return false
  let otherDesc = other.description
  if otherDesc == nil or otherDesc.typeFamily == nil:
    return false
  let desc = self.description
  let name = Util.toLower(otherDesc.identifier.id)
  var found = false
  for breedType in desc.breedsWith:
    if Util.toLower(breedType.mateType) == name:
      found = true
      break
  if not found:
    return false
  let requireTame = self.description.requireTame
  let tame = self.mob.isTame()
  if not requireTame:
    if tame != other.isTame():
      return false
  else:
    if not tame:
      return false
    if not other.isTame():
      return false
  if other.isSitting() and not other.description.breedable.allowSitting:
    return false
  if not self.mob.isInLove():
    return false
  other.isInLove()

proc mate(self: BreedableComponent, partner: Mob) {.impl: "breedablecomponent_mate".} =
  if self.mob.isInLove():
    for i in 0 ..< 16:
      self.handleMate(partner)
      let roll = rand01(self.mob.random)
      if self.description.extraBabyChance <= roll:
        return

proc handleMate(self: BreedableComponent, partner: Mob) {.impl: "breedablecomponent_handleMate".} =
  self.loveTicks = 0
  self.breedCooldown = self.breedCooldownTime
  if partner.getBreedableComponent() != nil:
    let other = partner.getBreedableComponent()
    other.loveTicks = 0
    other.breedCooldown = other.breedCooldownTime
  var cause = self.mob.getLevel().fetchEntity(self.loveCause, false)
  if cause == nil or not cause.hasCategory(EntityCategory(1)):
    cause = nil
    if partner.getBreedableComponent() != nil:
      let other = partner.getBreedableComponent()
      let found = other.mob.getLevel().fetchEntity(other.loveCause, false)
      if found != nil and found.hasCategory(EntityCategory(1)):
        cause = found
  let rng = addr self.mob.getLevel().getRandom()
  for i in 0 ..< 7:
    let px = self.mob.pos.x
    var r = rand01(rng[])
    var width = self.mob.width
    let x = (px - width) + (r + r) * width
    let ybase = self.mob.pos.y + 0.5'f32
    r = rand01(rng[])
    let pz = self.mob.pos.z
    let y = r * self.mob.height + ybase
    r = rand01(rng[])
    width = self.mob.width
    let z = (pz - width) + (r + r) * width
    let pos = Vec3(x: x, y: y, z: z)
    let g = rng[].nextGaussianVec3()
    let dir = Vec3(x: g.x * 0.02'f32, y: g.y * 0.02'f32, z: g.z * 0.02'f32)
    discard self.mob.getLevel().addParticle(ParticleType(0x11), pos, dir, 0)
  ExperienceOrb.spawnOrbs(self.mob.getRegion(), self.mob.getPos(), 1, 7, ExperienceOrbDropType(2), nil)
  self.mob.onMate(partner)
  if cause != nil:
    let packet = newEventPacket(Player(cause), Entity(self.mob), MinecraftEventingInteractionType(1))
    Player(cause).sendEventPacket(packet)
  let desc = self.description
  for entry in desc.breedsWith:
    if entry.mateType != GlobalScope.entityTypeToString(EntityType(partner.getEntityTypeId()), EntityTypeNamespaceRules(1)):
      continue
    let breedType = entry
    let child = EntityFactory.createBornEntity(initEntityDefinitionIdentifier(breedType.babyType), self.mob)
    if child == nil:
      break
    child.initParams.setMobParameter("parent", Entity(partner))
    if not child.hasCategory(EntityCategory(2)):
      break
    let tamed = if self.description.inheritTamed: self.mob.isTame() else: false
    child.setStatusFlag(EntityFlags(0x1b), tamed)
    child.setPersistent()
    if child.isTame() and self.description.inheritTamed:
      child.setOwner(self.mob.getOwnerId())
    let added = self.mob.getLevel().addEntity(self.mob.getRegion(), child)
    if added != nil:
      let baby = Mob(child)
      for name, inst in baby.getAttributes().instances:
        let mine = self.mob.getAttributes()[].getInstance(name)
        let theirs = partner.getAttributes()[].getInstance(name)
        if mine.getAttribute() != nil and theirs.getAttribute() != nil:
          let a = mine.getCurrentValue()
          let b = theirs.getCurrentValue()
          let c = inst.getCurrentValue()
          inst.setDefaultValue((b + a + c) * 0.3333333432674408'f32, 2)
        elif mine.getAttribute() != nil:
          let a = mine.getCurrentValue()
          let c = inst.getCurrentValue()
          inst.setDefaultValue((a + c) * 0.5'f32, 2)
        elif theirs.getAttribute() != nil:
          let b = theirs.getCurrentValue()
          let c = inst.getCurrentValue()
          inst.setDefaultValue((b + c) * 0.5'f32, 2)
      var roll = rand01(self.mob.random)
      if roll > self.description.mutationVariant:
        let variant =
          if (self.mob.random.genrand_int32() and 0x8000000'u32) != 0: self.mob.getVariant()
          else: partner.getVariant()
        child.setVariant(variant)
      roll = rand01(self.mob.random)
      if roll > self.description.mutationExtraVariant:
        let variant =
          if (self.mob.random.genrand_int32() and 0x8000000'u32) != 0: self.mob.getMarkVariant()
          else: partner.getMarkVariant()
        child.setMarkVariant(variant)
      roll = rand01(self.mob.random)
      if roll > self.description.mutationColor:
        let color =
          if (self.mob.random.genrand_int32() and 0x8000000'u32) != 0: self.mob.getColor()
          else: partner.getColor()
        child.setColor(color)
      let fromSelf = (self.mob.random.genrand_int32() and 0x8000000'u32) != 0
      child.setStrengthMax(if fromSelf: self.mob.getStrengthMax() else: partner.getStrengthMax())
      let strength = if fromSelf: self.mob.getStrength() else: partner.getStrength()
      let bonus = if truncInt32(rand01(self.mob.random)) <= 0: 1'i32 else: 0'i32
      child.setStrength(bonus +% strength)
      var params: VariantParameterList
      child.initParams(params)
      params.setMobParameter("other", Entity(self.mob))
      discard child.description[].executeTrigger(child, breedType.breedEvent, params)
      baby.onBorn(self.mob, partner)
    if cause != nil and child.getEntityTypeId() == 0x205319:
      MinecraftEventing.fireEventAwardAchievement(Player(cause), MinecraftEventingAchievementIds(0x3c))
      achievementsGrant(Player(cause), achBreedCow)
    break

proc setInLove(self: BreedableComponent, player: Player) {.impl: "breedablecomponent_setInLove".} =
  self.loveTicks = 600
  self.loveCause = if player != nil: player.getUniqueID() else: EntityUniqueID(id: -1)
  for i in 0 ..< 7:
    let g = self.mob.random.nextGaussianVec3()
    let dir = Vec3(x: g.x * 0.02'f32, y: g.y * 0.02'f32, z: g.z * 0.02'f32)
    let level = self.mob.getLevel()
    let pos = self.mob.randomHeartPos()
    discard level.addParticle(ParticleType(0x11), pos, dir, 0)
  self.mob.setStatusFlag(EntityFlags(7), true)
  self.mob.onLove()

proc getLoveTicks(self: BreedableComponent): int32 {.impl: "breedablecomponent_getLoveTicks".} = self.loveTicks

proc getLoveCause(self: BreedableComponent): Entity {.impl: "breedablecomponent_getLoveCause".} =
  let cause = self.mob.getLevel().fetchEntity(self.loveCause, false)
  if cause != nil and cause.hasCategory(EntityCategory(1)): cause else: nil

proc addAdditionalSaveData(self: BreedableComponent, tag: CompoundTag) {.impl: "breedablecomponent_addAdditionalSaveData".} =
  tag.putInt("InLove", self.loveTicks)
  tag.putInt64("LoveCause", self.loveCause.id)

proc readAdditionalSaveData(self: BreedableComponent, tag: CompoundTag) {.impl: "breedablecomponent_readAdditionalSaveData".} =
  self.loveTicks = tag.getInt("InLove")
  self.loveCause = EntityUniqueID(id: tag.getInt64("LoveCause"))
