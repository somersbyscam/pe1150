import std/strutils
import gamemath
import api
import game/achievements/progress
import "entityutil"

const
  hurtMinDist = 0.0001

template floatMod32(a, b: float32): float32 =
  a mod b

proc caravanLength(first: Mob): int32 =
  if first.isNil:
    return 0
  var cur: Entity = first
  var n = 1'i32
  while true:
    result = n
    cur = first.getRegion().getLevel().fetchEntity(Mob(cur).caravanTailID, false)
    if cur.isNil:
      break
    if not cur.hasCategory(EntityCategory(2)):
      break
    n = result + 1

proc abilityInvulnerable(): string =
  Abilities.INVULNERABLE

proc flyingPlayer(self: Mob): bool =
  EntityClassTree.isOfType(EntityType(self.getEntityTypeId()), EntityType(0x13f)) and
    Player(self).abilities.isFlying()

proc setDefaults(self: Mob) =
  self.unkd20 = true
  self.unke78 = 1.0
  self.unke8c = 1.0
  self.flightSpeed = 0.02
  self.riderRotLimit = 181.0
  self.unkf24 = 2000
  self.categories = self.categories or 2
  self.footSize = 0.5625
  for i in 0 ..< 2:
    construct(self.hand[i])
  for i in 0 ..< 4:
    construct(self.armor[i])
  construct(self.interpolator)
  self.lookingAtID = EntityUniqueID(id: -1)
  self.lastHurtMobID = EntityUniqueID(id: -1)
  self.lastHurtByMobID = EntityUniqueID(id: -1)
  self.lastHurtByPlayerID = EntityUniqueID(id: -1)
  self.caravanHeadID = EntityUniqueID(id: -1)
  self.caravanTailID = EntityUniqueID(id: -1)

proc finishConstruct(self: Mob) =
  self.enableAutoSendPosRot(true)
  self.entityData.defineInt(8, 0)
  self.entityData.defineByte(9, 0)
  self.entityData.defineInt64(0x26, 0)
  self.entityData.defineByte(10, 0)
  new(self.attributes)
  self.registerAttributes()
  self.lookControl = newLookControl(self)
  if self.bodyControl == nil:
    self.bodyControl = newBodyControl(self)
  new(self.sensing)
  construct(self.sensing[], self)
  self.footSize = 0.5625
  self.unkd14 = 0
  self.unkd10 = 0

proc getTimeAlongSwing(self: Mob): int32 {.impl: "mob_getTimeAlongSwing".} =
  self.swingTime

proc construct(self: Mob, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "mob_construct".} =
  construct(Entity(self), definitions, identifier)
  self.setDefaults()
  self.finishConstruct()

proc registerAttributes(self: Mob) {.impl: "mob_registerAttributes".} =
  let health = self.attributes[].registerAttribute(SharedAttributes.HEALTH)
  health.setDelegate(newHealthAttributeDelegate(health, self))
  health.setDefaultValue(20.0'f32, 2)
  self.attributes[].registerAttribute(SharedAttributes.ABSORPTION).setMaxValue(16.0'f32)
  self.attributes[].registerAttribute(SharedAttributes.KNOCKBACK_RESISTANCE).setDefaultValue(1.0'f32, 1)
  self.attributes[].registerAttribute(SharedAttributes.MOVEMENT_SPEED).setDefaultValue(0.699999988079071'f32, 2)
  self.attributes[].registerAttribute(SharedAttributes.LUCK).setRange(-1024.0'f32, 0.0'f32, 1024.0'f32)
  self.attributes[].registerAttribute(SharedAttributes.FALL_DAMAGE).setDefaultValue(1.0'f32, 2)
  self.attributes[].registerAttribute(SharedAttributes.FOLLOW_RANGE).setRange(0.0'f32, 16.0'f32, 2048.0'f32)
  for inst in self.attributes.instances.values:
    inst.resetToDefaultValue()

proc construct(self: Mob, level: Level) {.impl: "mob_constructV2".} =
  construct(Entity(self), level)
  self.setDefaults()
  self.finishConstruct()

proc reloadHardcodedClient(self: Mob, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "mob_reloadHardcodedClient".} =
  self.unk1d8 = true
  self.setLeashHolder(self.getLeashHolder())

proc initializeComponents(self: Mob, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "mob_initializeComponents".} =
  let m = cast[uint32](initMethod) and 0xff
  Entity_initializeComponents(self, initMethod, params)
  if not self.initialized:
    self.yBodyRot = 0
    self.yBodyRotOld = 0
    self.unkec8 = 0
    self.hurtDuration = 0
    self.hurtTime = 0
    self.hurtDir = 0
    self.noActionTime = 0
    self.xxa = 0
    self.yya = 0
    self.yRotA = 0
    self.attackTime = 0
    self.deathTime = 0
    self.unkd14 = 0
    self.unkd10 = 0
    self.unkd1c = 0
    self.unkd18 = 0
    self.unke8c = 1.0
    self.unkcf4 = 20
    self.unk1d8 = true
    self.handDropChance = [0.08500000089406967'f32, 0.08500000089406967'f32]
    self.armorDropChance = [0.08500000089406967'f32, 0.08500000089406967'f32,
                            0.08500000089406967'f32, 0.08500000089406967'f32]
  let changed = self.definitionList.getChangedDescription()
  if m > 6 or ((0x43'u32 shr (m and 0x1f)) and 1) == 0:
    for attr in changed.attributes:
      let inst = self.attributes[].registerAttribute(Attribute.getByName(attr.name)[])
      if inst.getAttribute() != nil:
        let defMin = inst.getDefaultValue(0)
        let defMax = inst.getDefaultValue(1)
        let oldMax = inst.getMaxValue()
        var lo = if attr.min != 1.1754943508222875e-38'f32: attr.min else: defMin
        var hi = if attr.max != 3.4028234663852886e+38'f32: attr.max else: defMax
        if not (hi >= lo):
          swap(lo, hi)
        inst.setDefaultValue(lo, 0)
        inst.setDefaultValue(hi, 1)
        let rolled = attr.value.getValue(self.random)
        var value = rolled
        value = maxss(rolled, lo)
        if hi < rolled:
          value = hi

        if inst.getAttribute().name == SharedAttributes.HEALTH.name:
          value = float32(ftoi(round(value)))
          inst.setDefaultValue(value, 1)
          hi = value
        let mode = int32(inst.getAttribute()[].getRedefinitionMode())
        if mode == 1:
          inst.setDefaultValue(value, 2)
          inst.recalculateModifiers()
        elif mode == 0:
          let cur = inst.getCurrentValue()
          if zfEq(cur, oldMax):
            inst.setDefaultValue(value, 2)
          else:
            var clamped = lo
            clamped = maxss(lo, cur)
            if hi < cur:
              clamped = hi
            if zfNe(clamped, inst.getCurrentValue()):
              inst.setDefaultValue(clamped, 2)
            inst.setDefaultValueOnly(value)
    if m != 5:
      for inst in self.attributes.instances.values:
        inst.resetToDefaultValue()
  self.createAIGoals()
  if changed.leashable != nil:
    discard tryInitComponent(self.description.leashable != nil, self.leashableComponent,
      newLeashableComponent(self))
  if changed.breathable != nil:
    discard tryInitComponent(self.description.breathable != nil, self.breathableComponent,
      newBreathableComponent(self))
  if changed.lookAt != nil:
    discard tryInitComponent(self.description.lookAt != nil, self.lookAtComponent,
      makeRef(LookAtComponent, self))
  if changed.teleport != nil:
    discard tryInitComponent(self.description.teleport != nil, self.teleportComponent,
      makeRef(TeleportComponent, self))
  if changed.boostable != nil:
    discard tryInitComponent(self.description.boostable != nil, self.boostableComponent,
      makeRef(BoostableComponent, self))
  if changed.healable != nil:
    discard tryInitComponent(self.description.healable != nil, self.healableComponent,
      makeRef(HealableComponent, self))
  if changed.breedable != nil:
    if not tryInitComponent(self.description.breedable != nil, self.breedableComponent,
        newBreedableComponent(self)):
      self.setStatusFlag(EntityFlags(7), false)
  if changed.angry != nil:
    if self.description.angry == nil:
      self.angryComponent = nil
      self.setStatusFlag(EntityFlags(0x18), false)
    else:
      discard tryInitComponent(true, self.angryComponent, makeRef(AngryComponent, self))
  let d = self.description
  self.unkd20 = d.floatsInLiquid != nil
  self.unkd21 = d.burnsInDaylight != nil
  if d.defaultLookAngle != nil:
    self.unke88 = d.defaultLookAngle.value
  if d.flyingSpeed != nil:
    self.flightSpeed = d.flyingSpeed.value
  if d.walkAnimationSpeed != nil:
    self.unke78 = d.walkAnimationSpeed.value
  if d.frictionModifier != nil:
    self.unke8c = d.frictionModifier.value
  self.wantsJockey = d.wantsJockey != nil
  if d.attack != nil:
    let dmg = d.attack.damage.min
    self.attributes[].registerAttribute(SharedAttributes.ATTACK_DAMAGE).setRange(dmg, dmg, dmg)
  if changed.equipment != nil and self.description.equipment != nil and m != 1 and m != 6:
    let table = self.getLevel().getLootTables().lookupByName(self.description.equipment.table,
      self.getLevel().getServerResourcePackManager())
    if table != nil:
      var builder = initLootTableContextBuilder(self.getLevel())
      builder.withThisEntity(self)
      var context = builder.create()
      for item in table.getRandomItems(self.random, context):
        if not item.isArmorItem():
          self.setCarriedItem(item)
        else:
          self.setArmor(ArmorSlot(ArmorItem.getSlotForItem(item)), item)
  if changed.spellEffects != nil and m == 5 and self.description.spellEffects != nil:
    for name in self.description.spellEffects.removeEffects:
      let effect = MobEffect.getByName(name)
      if effect != nil:
        self.removeEffect(effect.getId())
    for e in self.description.spellEffects.addEffects:
      let id = e.getId()
      if id >= 0 and id < int32(self.effects.len) and self.effects[id] != MobEffectInstance.NO_EFFECT:
        self.effects[id].update(e)
      else:
        self.addEffect(e)
  let count = cast[uint32](self.definitionList.size())
  if changed.movementBasic != nil or changed.movementSway != nil or changed.movementSkip != nil or
      changed.movementJump != nil or changed.movementFly != nil:
    self.moveControl = nil
    var chosen {.cursor.}: MoveControlDescription = nil
    var k = 1'u32
    while k <= count:

      let part = self.definitionList.buildDescriptionFrom(count - k, count)
      if part.movementBasic != nil:
        self.moveControl = newMoveControl(self)
        chosen = part.movementBasic
      elif part.movementSway != nil:
        self.moveControl = newSwimMoveControl(self)
        chosen = part.movementSway
      elif part.movementSkip != nil:
        self.moveControl = newHopMoveControl(self)
        chosen = part.movementSkip
      elif part.movementJump != nil:
        self.moveControl = newSlimeMoveControl(self)
        chosen = part.movementJump
      elif part.movementFly != nil:
        self.moveControl = newVexMoveControl(self)
        chosen = part.movementFly
      if self.moveControl != nil:
        break
      inc k
    if self.moveControl != nil:
      self.moveControl.initializeFromDefinition(chosen)
  if changed.jumpStatic != nil or changed.jumpDynamic != nil:
    self.jumpControl = nil
    var k = 1'u32
    while k <= count:
      let part = self.definitionList.buildDescriptionFrom(count - k, count)
      if part.jumpStatic != nil:
        self.jumpControl = newJumpControl(self)
      elif part.jumpDynamic != nil:
        self.jumpControl = newDynamicJumpControl(self)
      if self.jumpControl != nil:
        break
      inc k
  if changed.navigationWalk != nil or changed.navigationFloat != nil or changed.navigationClimb != nil or
      changed.navigationSwim != nil:
    self.navigation = nil
    self.setSwimmer(false)
    var chosen {.cursor.}: NavigationDescription = nil
    var k = 1'u32
    while k <= count:
      let part = self.definitionList.buildDescriptionFrom(count - k, count)
      if part.navigationWalk != nil:
        self.navigation = newPathNavigation(self)
        chosen = part.navigationWalk
      elif part.navigationFloat != nil:
        let nav = FloatNavigation()
        construct(PathNavigation(nav), self)
        self.navigation = nav
        chosen = part.navigationFloat
      elif part.navigationClimb != nil:
        let nav = WallClimberPathNavigation()
        construct(PathNavigation(nav), self)
        self.navigation = nav
        chosen = part.navigationClimb
      elif part.navigationSwim != nil:
        let nav = WaterBoundPathNavigation()
        construct(PathNavigation(nav), self)
        nav.unk54 = self
        nav.avoidWater = false
        nav.canFloat = true
        self.navigation = nav
        chosen = part.navigationSwim
        self.setSwimmer(true)
      if self.navigation != nil:
        break
      inc k
    self.navigation.initializeFromDefinition(chosen)

proc resetAttributes(self: Mob) {.impl: "mob_resetAttributes".} =
  for inst in self.attributes.instances.values:
    inst.resetToDefaultValue()

proc createAIGoals(self: Mob) {.impl: "mob_createAIGoals".} =
  if self.description != nil:
    self.goalSelector.stopGoals()
    self.goalSelector.clearGoals()
    self.targetSelector.clearGoals()
    for def in self.description.goals:
      let goal = GoalDefinition.CreateGoal(self, def)
      if goal != nil:
        if not goal.isTargetGoal():
          self.goalSelector.addGoal(def.priority, goal)
        else:
          self.targetSelector.addGoal(def.priority, goal)

proc getAttributes(self: Mob): ref BaseAttributeMap {.impl: "mob_getAttributes".} =
  self.attributes

proc removeEffect(self: Mob, id: int32) {.impl: "mob_removeEffect".} =
  if id < int32(self.effects.len) and id >= 0:
    if self.effects[id] != MobEffectInstance.NO_EFFECT:
      self.onEffectRemoved(self.effects[id])
      self.effects[id] = MobEffectInstance.NO_EFFECT

proc addEffect(self: Mob, effect: MobEffectInstance) {.impl: "mob_addEffect".} =
  if self.canBeAffected(effect):
    let id = effect.getId()
    let need = max(cast[uint32](id + 1), uint32(self.effects.len))
    while uint32(self.effects.len) < need:
      self.effects.add MobEffectInstance.NO_EFFECT
    if self.effects[id] != MobEffectInstance.NO_EFFECT:
      self.effects[id].update(effect)
      self.onEffectUpdated(self.effects[id])
    else:
      self.effects[id] = effect
      self.onEffectAdded(self.effects[id])

proc destruct(self: Mob) {.impl: "mob_destruct".} =
  self.effects.setLen(0)
  self.moveControl = nil
  self.jumpControl = nil
  self.navigation = nil
  self.targetSelector.clearGoals()
  self.goalSelector.clearGoals()
  self.sensing = nil
  self.bodyControl = nil
  self.lookControl = nil
  self.attributes = nil
  Entity_destruct(self)

proc hasComponent(self: Mob, name: string): bool {.impl: "mob_hasComponent".} =
  if Entity_hasComponent(self, name):
    return true
  for i in 0 ..< self.effects.len:
    if self.effects[i] != MobEffectInstance.NO_EFFECT:
      if self.effects[i].getComponentName() == name:
        return true
  let it = EnchantUtils.getRandomItemWith(EnchantUtils.getEnchantmentId(name), self, EquipmentFilter(4))
  if not it.valid:
    false
  elif it.item == nil:
    false
  else:
    not it[].isNull()

proc getVillage(self: Mob): var WeakRef[Village] {.impl: "mob_getVillage".} =
  self.village

proc canSee(self: Mob, target: Entity): bool {.impl: "mob_canSee".} =
  let a = Vec3(x: self.pos.x, y: self.pos.y + self.getHeadHeight(), z: self.pos.z)
  let b = Vec3(x: target.pos.x, y: target.pos.y + target.getHeadHeight(), z: target.pos.z)
  let hit = self.getRegion().clip(a, b, false, true, 200, false)
  (int32(hit.kind) and not 1'i32) == 2

proc isPickable(self: Mob): bool {.impl: "mob_isPickable".} =
  not self.isRemoved()

proc isPushable(self: Mob): bool {.impl: "mob_isPushable".} =
  if self.isRemoved():
    false
  else:
    not self.isImmobile()

proc getHeadHeight(self: Mob): float32 {.impl: "mob_getHeadHeight".} =
  self.height * 0.85'f32

proc getVoicePitch(self: Mob): float32 {.impl: "mob_getVoicePitch".} =
  let baby = self.isBaby()
  let a = nextFloat(self.random)
  let b = nextFloat(self.random)
  let base = if baby: 1.5'f32 else: 1.0'f32
  base + (-b + a) * 0.2'f32

proc getAmbientSoundPostponeTicks(self: Mob): int32 {.impl: "mob_getAmbientSoundPostponeTicks".} =
  160

proc isHeadInWater(self: Mob): bool {.impl: "mob_isHeadInWater".} =
  let p = self.getAttachPos(EntityLocation(3))
  self.getRegion().getMaterial(initBlockPos(p)).isType(MaterialType(5))

proc isFloorMagma(self: Mob, pos: BlockPos): bool {.impl: "mob_isFloorMagma".} =
  self.getRegion().getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value == Block.mMagmaBlock.blockId.value

proc checkTotemDeathProtection(self: Mob, source: EntityDamageSource): bool {.impl: "mob_checkTotemDeathProtection".} =
  if int32(source.getCause()) == 0xc or int32(source.getCause()) == 0xd:
    return false
  if self.getEquippedTotem()[].isNull():
    return false
  let health = self.getMutableAttribute(SharedAttributes.HEALTH)
  health.addBuff(newInstantaneousAttributeBuff(1.0'f32 - health.getCurrentValue(), AttributeBuffType(9)))
  self.removeAllEffects()
  var regen: MobEffectInstance
  construct(regen, MobEffect.REGENERATION.getId(), 800, 1)
  self.addEffect(regen)
  var absorb: MobEffectInstance
  construct(absorb, MobEffect.ABSORPTION.getId(), 100, 1)
  self.addEffect(absorb)
  var fire: MobEffectInstance
  construct(fire, MobEffect.FIRE_RESISTANCE.getId(), 800, 1)
  self.addEffect(fire)
  self.level.broadcastEntityEvent(self, EntityEvent(0x41), 0)
  self.level.broadcastDimensionEvent(self.getRegion(), LevelEvent(0x41c), self.getPos(), 0, nil)
  discard self.consumeTotem()
  true

proc hasTotemEquipped(self: Mob): bool {.impl: "mob_hasTotemEquipped".} =
  not self.getEquippedTotem()[].isNull()

proc removeAllEffects(self: Mob) {.impl: "mob_removeAllEffects".} =
  self.entityData.setByte(9, 0)
  self.entityData.setInt(8, 0)
  for i in 0 ..< 25:
    if i < self.effects.len:
      if self.effects[i] != MobEffectInstance.NO_EFFECT:
        self.onEffectRemoved(self.effects[i])
        self.effects[i] = MobEffectInstance.NO_EFFECT
  self.entityData.setByte(9, 0)
  self.entityData.setInt(8, 0)

proc hasBoundOrigin(self: Mob): bool {.impl: "mob_hasBoundOrigin".} =
  self.boundOriginSet

proc getBoundOrigin(self: Mob): BlockPos {.impl: "mob_getBoundOrigin".} =
  self.boundOrigin

proc setBoundOrigin(self: Mob, pos: BlockPos) {.impl: "mob_setBoundOrigin".} =
  self.boundOrigin = pos
  self.boundOriginSet = true

proc setOffhandSlot(self: Mob, item: ItemInstance) {.impl: "mob_setOffhandSlot".} =
  if not item.isNull():
    discard self.hand[1].assign(item)
  else:
    self.hand[1].setNull()

proc getOffhandSlot(self: Mob): ptr ItemInstance {.impl: "mob_getOffhandSlot".} =
  addr self.hand[1]

proc hasPriorityAmmunition(self: Mob): bool {.impl: "mob_hasPriorityAmmunition".} =
  not self.hand[1].isNull() and self.hand[1].item != nil and self.hand[1].item.id == Item.mArrow.id

proc getEquippedTotem(self: Mob): ptr ItemInstance {.impl: "mob_getEquippedTotem".} =
  if not self.hand[1].isNull() and self.hand[1].item == Item.mTotem:
    addr self.hand[1]
  elif not self.hand[0].isNull() and self.hand[0].item == Item.mTotem:
    addr self.hand[0]
  else:
    addr ItemInstance.EMPTY_ITEM

proc consumeTotem(self: Mob): bool {.impl: "mob_consumeTotem".} =
  if not self.hand[1].isNull() and self.hand[1].item == Item.mTotem:
    self.hand[1].setNull()
    return true
  let carried = self.getCarriedItem()
  if carried[].isNull():
    return false
  if carried.item != Item.mTotem:
    return false
  var empty: ItemInstance
  construct(empty)
  self.setCarriedItem(empty)
  true

proc playAmbientSound(self: Mob) {.impl: "mob_playAmbientSound".} =
  let head = self.getAttachPos(EntityLocation(3))
  var event = 11'i32
  if not self.getRegion().getMaterial(initBlockPos(head)).isType(MaterialType(5)):
    event = 9'i32 + (if self.isBaby(): 1'i32 else: 0'i32)
  self.playSound(LevelSoundEvent(event), self.getAttachPos(EntityLocation(3)), -1)

proc playSpawnSound(self: Mob) {.impl: "mob_playSpawnSound".} =
  let head = self.getAttachPos(EntityLocation(3))
  var event = 11'i32
  if not self.getRegion().getMaterial(initBlockPos(head)).isType(MaterialType(5)):
    event = 9'i32 + (if self.isBaby(): 1'i32 else: 0'i32)
  self.playSynchronizedSound(LevelSoundEvent(event), self.getAttachPos(EntityLocation(3)), -1, false)

proc baseTick(self: Mob) {.impl: "mob_baseTick".} =
  self.attackAnimOld = self.attackAnim
  Entity_baseTick(self)
  self.tickLeash()
  if not self.isImmobile():
    let t = cast[uint32](self.ambientSoundTime)
    self.ambientSoundTime = cast[int32](t + 1)
    if (t and 0xf) == 0:
      let n = cast[uint32](self.unkf24)
      var r = 0'u32
      if n != 0:
        r = self.random.genrand_int32() mod n
      if cast[int32](r) < self.ambientSoundTime:
        self.ambientSoundTime = -self.getAmbientSoundPostponeTicks()
        self.playAmbientSound()
  if self.isAlive():
    block suffocate:
      for r in self.riders:
        if r.hasCategory(EntityCategory(1)):
          if self.level.isClientSide() and self.isInWall():
            discard self.hurt(newEntityDamageSource(EntityDamageCause(4)), 1, true, false)
          break suffocate
      if self.isInWall():
        discard self.hurt(newEntityDamageSource(EntityDamageCause(4)), 1, true, false)
  self.tickMagmaDamage()
  self.unkd10 = self.unkd14
  if 0 < self.attackTime:
    self.attackTime = self.attackTime - 1
  if 0 < self.hurtTime:
    self.hurtTime = self.hurtTime - 1
  if 0 < self.invulnerableTime:
    self.invulnerableTime = self.invulnerableTime - 1
  if self.lastHurtByMobID.id != -1:
    var drop = self.lastHurtByMobTimestamp < 1
    if not drop:
      let e = self.level.fetchEntity(self.lastHurtByMobID, false)
      drop = e.isNil or not e.isAlive()
    if drop:
      self.setLastHurtByMob(nil)
  if self.lastHurtByPlayerID.id != -1:
    var drop = self.unkd04 < 1
    if not drop:
      let e = self.level.fetchEntity(self.lastHurtByPlayerID, false)
      drop = e.isNil or not e.isAlive()
    if drop:
      self.setLastHurtByPlayer(nil)
  if ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue()) < 1:
    self.tickDeath()
  if 0 < self.lastHurtByMobTimestamp:
    self.lastHurtByMobTimestamp = self.lastHurtByMobTimestamp - 1
  if 0 < self.unkd04:
    self.unkd04 = self.unkd04 - 1
  if 0.0'f32 < self.getAttribute(SharedAttributes.HEALTH).getCurrentValue():
    for inst in self.attributes.instances.values:
      AttributeInstance_tick(inst)
  self.sendDirtyMobData()
  self.tickEffects()
  if self.isSprinting() and not self.isInWater():
    self.doSprintParticleEffect()
  self.unkea4 = self.unkea0
  self.yBodyRotOld = self.yBodyRot
  self.yHeadRotOld = self.yHeadRot
  self.rotPrev.y = self.rot.y
  self.rotPrev.x = self.rot.x

proc tickMagmaDamage(self: Mob) {.impl: "mob_tickMagmaDamage".} =
  self.onMagma = false
  if not self.isFireImmune() and not self.isSneaking() and not self.isRiding():
    let boots = self.getArmor(ArmorSlot(3))
    if boots.valid and boots.item != nil and not boots[].isNull():
      for e in boots[].getEnchantsFromUserData().getEnchants(0):
        if e.getEnchantType() == 0x19:
          return
    let box = self.aabb.shrink(Vec3(x: 0.125, y: 0, z: 0.125)).expanded(Vec3(x: 0, y: -0.1875, z: 0))
    if self.getRegion().containsMagmaBlock(box):
      let source = newEntityDamageByBlockSource(FullBlock(id: Block.mMagmaBlock.blockId, data: 0),
        EntityDamageCause(0x16))
      discard self.hurt(source, 1, true, false)
      self.onMagma = true

proc getHealth(self: Mob): int32 {.impl: "mob_getHealth".} =
  ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue())

proc tickAttributes(self: Mob) {.impl: "mob_tickAttributes".} =
  for inst in self.attributes.instances.values:
    AttributeInstance_tick(inst)

proc sendDirtyMobData(self: Mob) {.impl: "mob_sendDirtyMobData".} =
  if not self.getLevel().isClientSide():
    let dirty = self.attributes[].getDirtyAttributes()
    if dirty.len != 0:
      self.getDimension().sendPacketForEntity(self, newUpdateAttributesPacket(self, dirty), nil)
      self.attributes[].clearDirtyAttributes()
    if self.entityData.minDirty <= self.entityData.maxDirty:
      let packet = SetEntityDataPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(),
        items: self.entityData.packDirty())
      self.getDimension().sendPacketForEntity(self, packet, nil)

proc tickEffects(self: Mob) {.impl: "mob_tickEffects".} =
  let n = self.effects.len
  for i in 0 ..< n:
    if i >= self.effects.len:
      break
    if not self.effects[i].tick(self):
      if i < self.effects.len and self.effects[i] != MobEffectInstance.NO_EFFECT:
        self.onEffectRemoved(self.effects[i])
        self.effects[i] = MobEffectInstance.NO_EFFECT
  if self.effectsDirty:
    if not self.getLevel().isClientSide():
      self.updateInvisibilityStatus()
    self.effectsDirty = false
  let color = self.entityData.getInt(8)
  let ambient = self.entityData.getInt8(9)
  var active = color != 0
  for i in 0 ..< self.effects.len:
    if self.effects[i] != MobEffectInstance.NO_EFFECT:
      active = true
      break
  if active:
    let invisible = self.isInvisible()
    let roll = self.random.genrand_int32()
    var show = if not invisible: (roll and 0x8000000'u32) != 0 else: roll mod 15 == 0
    if 0 < ambient:
      let second = self.random.genrand_int32()
      show = show and second mod 5 == 0
    if show:
      let px = self.pos.x
      let fx = nextFloat(self.random) + -0.5'f32
      let py = self.pos.y
      let w = self.width
      let fy = nextFloat(self.random)
      let pz = self.pos.z
      let h = self.height
      let off = self.heightOffset
      let fz = nextFloat(self.random)
      let p = Vec3(x: fx * w + px, y: (py - off) + fy * h, z: (fz + -0.5'f32) * self.width + pz)
      discard self.getLevel().addParticle(ParticleType(if 0 < ambient: 0x1b else: 0x1a), p, Vec3.ZERO, color)

proc updateSprintingState(self: Mob) {.impl: "mob_updateSprintingState".} =
  if self.isSprinting() and not self.isInWater():
    self.doSprintParticleEffect()

proc frostWalk(self: Mob) {.impl: "mob_frostWalk".} =
  if not self.level.isClientSide():
    let boots = self.getArmor(ArmorSlot(3))
    if boots.valid and boots.item != nil:
      if not boots[].isNull():
        let region = self.getRegion()
        let enchants = boots[].getEnchantsFromUserData().getEnchants(0)
        let center = initBlockPos(self.pos)
        var found = false
        var radius = 0'i32
        for e in enchants:
          if e.getEnchantType() == 0x19:
            radius = e.getEnchantLevel() + 2
            found = true
        if found:
          for dx in -radius .. radius:
            for dz in -radius .. radius:
              let above = BlockPos(x: center.x + dx, y: center.y - 1, z: center.z + dz)
              let target = BlockPos(x: above.x, y: center.y - 2, z: above.z)
              if region.getBlockID(above).value == Block.mAir.blockId.value:
                if region.getBlock(target).getMaterial().isType(MaterialType(5)):
                  if region.getData(target) == 0:
                    if region.mayPlace(Block.mFrostedIce.blockId, target, 0, self, false, nil):
                      discard region.setBlock(target, Block.mFrostedIce.blockId, 3)

proc isFrostWalking(self: Mob): bool {.impl: "mob_isFrostWalking".} =
  let bp = initBlockPos(self.pos)
  let blk = self.region.getBlock(BlockPos(x: bp.x, y: bp.y -% 2, z: bp.z))
  if blk.blockId.value == Block.mFrostedIce.blockId.value:
    let v = Vec3(x: self.pos.x - self.posOld.x, y: self.pos.y - self.posOld.y, z: self.pos.z - self.posOld.z).xz()
    if 0.1'f32 < abs(sqrt(v.z * v.z + v.x * v.x + v.y * v.y) * 3.0'f32):
      return true
  false

proc tickDeath(self: Mob) {.impl: "mob_tickDeath".} =
  let t = self.deathTime
  self.deathTime = t + 1
  if 19 < t and not self.unkf28:
    if not self.level.isClientSide():
      let kind = (if self.hasCategory(EntityCategory(1)): 1 else: 0) or 2
      ExperienceOrb.spawnOrbs(self.getRegion(), self.getPos(), self.getExperienceReward(),
        ExperienceOrbDropType(kind), nil)
    self.unkf28 = true
    if not self.hasCategory(EntityCategory(1)):
      self.remove()
    else:
      self.setStatusFlag(EntityFlags(0xe), false)
      self.setStatusFlag(EntityFlags(5), true)
    self.spawnDeathParticles()

proc setInvisible(self: Mob, value: bool) {.impl: "mob_setInvisible".} =
  self.setStatusFlag(EntityFlags(14), not value)
  self.setStatusFlag(EntityFlags(5), value)

proc spawnAnim(self: Mob) {.impl: "mob_spawnAnim".} =
  discard

proc lerpTo(self: Mob, pos: Vec3, rot: Vec2, steps: int32) {.impl: "mob_lerpTo".} =
  self.interpolator.lerpTo(pos, rot, steps)

proc normalTick(self: Mob) {.impl: "mob_normalTick".} =
  Entity_normalTick(self)
  template rules: untyped = self.level.getGameRules()

  if not self.getLevel().isClientSide() and rules.hasRule("allowmobs") and not rules.getBool("allowmobs") and
      not self.canExistWhenDisallowMob():
    self.remove()
  if (self.onLadder(true) and self.canClimb()) or self.isClimbing():
    self.fallDistance = 0
  if 0 < self.arrowCount:
    let t = self.unkf70
    if t < 1:
      self.unkf70 = 59
    else:
      self.unkf70 = t - 1
      if t < 2:
        self.arrowCount = self.arrowCount - 1
  let target = self.getTarget()
  if not target.isNil and target.getEntityTypeId() == 0x13f and
      Player(target).abilities.getBool(abilityInvulnerable()):
    self.setTarget(nil)
  self.interpolator.tick(self)
  self.aiStep()
  let dx = self.pos.x - self.posOld.x
  let dz = self.pos.z - self.posOld.z
  let dist = sqrt(dz * dz + dx * dx)
  var targetRot = self.yBodyRot
  let old = self.unke9c
  self.unke98 = old
  var step = 0.0'f32
  var f = 0.0'f32
  if 0.05'f32 < dist:
    step = dist * 3.0'f32
    targetRot = float32(arctan2(float64(dz), float64(dx))) * Math.RADDEG + -90.0'f32
    f = 1.0
  if not (0.0'f32 >= self.attackAnim):
    targetRot = self.rot.y
  let g = if self.onGround: f else: 0.0'f32
  self.unke9c = (g - old) * 0.3'f32 + old
  var yaw: float32
  if not self.useNewAi():
    var d = targetRot - self.yBodyRot
    while not (d >= -180.0'f32):
      d = d + 360.0'f32
    while 180.0'f32 <= d:
      d = d + -360.0'f32
    let body = self.yBodyRot + d * 0.3'f32
    self.yBodyRot = body
    yaw = self.rot.y
    var h = yaw - body
    while not (h >= -180.0'f32):
      h = h + 360.0'f32
    while 180.0'f32 <= h:
      h = h + -360.0'f32
    let behind = not (h >= -90.0'f32)
    let ahead = 90.0'f32 <= h
    if self.ride.isNil or not self.ride.inheritRotationWhenRiding:
      h = maxss(h, -75.0'f32)
      h = minss(h, 75.0'f32)
      self.yBodyRot = yaw - h
      if 2500.0'f32 < h * h:
        self.yBodyRot = (yaw - h) + h * 0.2'f32
    if ahead or behind:
      step = -step
  else:
    self.bodyControl.clientTick()
    yaw = self.rot.y
  block:
    var p = self.rotPrev.y
    if not (yaw - p >= -180.0'f32):
      while true:
        p = p + -360.0'f32
        if yaw - p >= -180.0'f32: break
      self.rotPrev.y = p
    if 180.0'f32 <= yaw - p:
      while true:
        p = p + 360.0'f32
        if not (180.0'f32 <= yaw - p): break
      self.rotPrev.y = p
  block:
    let cur = self.yBodyRot
    var p = self.yBodyRotOld
    if not (cur - p >= -180.0'f32):
      while true:
        p = p + -360.0'f32
        if cur - p >= -180.0'f32: break
      self.yBodyRotOld = p
    if 180.0'f32 <= cur - p:
      while true:
        p = p + 360.0'f32
        if not (180.0'f32 <= cur - p): break
      self.yBodyRotOld = p
  block:
    let cur = self.rot.x
    var p = self.rotPrev.x
    if not (cur - p >= -180.0'f32):
      while true:
        p = p + -360.0'f32
        if cur - p >= -180.0'f32: break
      self.rotPrev.x = p
    if 180.0'f32 <= cur - p:
      while true:
        p = p + 360.0'f32
        if not (180.0'f32 <= cur - p): break
      self.rotPrev.x = p
  block:
    let cur = self.yHeadRot
    var p = self.yHeadRotOld
    if not (cur - p >= -180.0'f32):
      while true:
        p = p + -360.0'f32
        if cur - p >= -180.0'f32: break
      self.yHeadRotOld = p
    if 180.0'f32 <= cur - p:
      while true:
        p = p + 360.0'f32
        if not (180.0'f32 <= cur - p): break
      self.yHeadRotOld = p
  self.updateWalkAnim()
  self.unkea0 = self.unkea0 + step
  if 0.1'f32 < abs(step):
    self.frostWalk()
  self.glidingTicks = if self.getStatusFlag(EntityFlags(0x1e)): self.glidingTicks + 1 else: 0'i32
  if not self.getLevel().isClientSide() and self.entityData.minDirty <= self.entityData.maxDirty:
    let packet = SetEntityDataPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(),
      items: self.entityData.packDirty())
    self.getDimension().sendPacketForEntity(self, packet, nil)
  if self.getLevel().isClientSide():
    self.playMovementSound(self.onGround)

proc isGliding(self: Mob): bool {.impl: "mob_isGliding".} =
  self.getStatusFlag(EntityFlags(30))

proc heal(self: Mob, amount: int32) {.impl: "mob_heal".} =
  if ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue()) < 1 or self.isInvertedHealAndHarm():
    if ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue()) < 1:
      return
    self.getMutableAttribute(SharedAttributes.HEALTH).addBuff(
      newInstantaneousAttributeBuff(float32(amount), AttributeBuffType(4)))
  else:
    self.getMutableAttribute(SharedAttributes.HEALTH).addBuff(
      newInstantaneousAttributeBuff(float32(amount), AttributeBuffType(3)))

proc actuallyHeal(self: Mob, amount: int32) {.impl: "mob_actuallyHeal".} =
  let inverted = self.isInvertedHealAndHarm()
  if 0 < ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue()):
    let v = if inverted: -amount else: amount
    self.getMutableAttribute(SharedAttributes.HEALTH).addBuff(
      newInstantaneousAttributeBuff(float32(v), AttributeBuffType(3)))

proc healEffects(self: Mob, amount: int32) {.impl: "mob_healEffects".} =
  self.invulnerableTime = 10

proc isInvertedHealAndHarm(self: Mob): bool {.impl: "mob_isInvertedHealAndHarm".} =
  EntityClassTree.isTypeInstanceOf(EntityType(self.getEntityTypeId()), EntityType(0x10b00))

proc doFireHurt(self: Mob, damage: int32): bool {.impl: "mob_doFireHurt".} =
  if self.getEffect(MobEffect.FIRE_RESISTANCE) != nil:
    return false
  Entity_doFireHurt(self, damage)

proc hasEffect(self: Mob, effect: MobEffect): bool {.impl: "mob_hasEffect".} =
  let id = cast[uint32](effect.getId())
  if id < uint32(self.effects.len):
    self.effects[id] != MobEffectInstance.NO_EFFECT
  else:
    false

proc getMeleeWeaponDamageBonus(self: Mob, target: Mob): int32 {.impl: "mob_getMeleeWeaponDamageBonus".} =
  let carried = self.getCarriedItem()
  if carried.valid and carried.item != nil:
    if not carried[].isNull():
      let dmg = carried[].getAttackDamage()
      return EnchantUtils.getMeleeDamageBonus(target, self) + dmg
  0

proc getMeleeKnockbackBonus(self: Mob): int32 {.impl: "mob_getMeleeKnockbackBonus".} =
  let carried = self.getCarriedItem()
  if not carried.valid or carried.item == nil or carried[].isNull() or
      carried[].getId() == int32(Item.mEnchanted_book.id):
    return 0
  EnchantUtils.getEnchantLevel(0xc, carried[])

proc hurtImpl(self: Mob, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "mob_hurtImpl".} =
  if self.getLevel().isClientSide():
    return false
  self.noActionTime = 0
  self.walkAnimSpeed = 1.5
  let fd = float32(damage) * EnchantUtils.getDamageReduction(source, self)
  var d = ftoi(fd)
  if source.isEntitySource():
    let e = source.getEntity()
    if not e.isNil and e.hasCategory(EntityCategory(2)):
      if not e.hasCategory(EntityCategory(1)):
        self.setLastHurtByMob(Mob(e))
      else:
        self.setLastHurtByPlayer(Player(e))
      EnchantUtils.doPostHurtEffects(self, Mob(e))
  if fd < float32(d):
    d = d - 1
  block window:
    if self.invulnerableTime == 20:
      if self.getChainedDamageEffects():
        d = d + self.unkec8
        break window
    if self.invulnerableTime < 11:
      self.unkec8 = 0
    elif d <= self.unkec8:
      return false
  if not self.getLevel().isClientSide():
    if self.getDamageSensorComponent() != nil:
      let cur = ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue())
      if not self.getDamageSensorComponent()[].recordDamage(source.getEntity(), source.getCause(),
          d - self.unkec8, cur - d <= self.unkec8):
        return false
    self.actuallyHurt(d - self.unkec8, source, false)
  self.hurtEffects(source, d, knock, ignite)

proc hurtEffects(self: Mob, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "mob_hurtEffects".} =
  if self.getLevel().isClientSide():
    return false
  if self.hasCategory(EntityCategory(1)) and Player(self).abilities.getBool(abilityInvulnerable()):
    return false
  var res = false
  var fresh = false
  if self.invulnerableTime == 20 and self.getChainedDamageEffects():
    self.unkec8 = damage
    self.unkcf4 = ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue())
    res = true
  elif self.invulnerableTime < 11:
    self.unkec8 = damage
    self.unkcf4 = ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue())
    self.invulnerableTime = 20
    self.hurtTime = 10
    self.hurtDuration = 10
    fresh = true
  else:
    if damage <= self.unkec8:
      return false
    self.unkec8 = damage
  let attacker = source.getEntity()
  let direct = source.getDamagingEntity()
  block fire:
    if attacker.isNil or not ignite:
      if direct.isNil:
        break fire
      if not direct.isOnFire():
        if direct.getProjectileComponent() == nil:
          break fire
        if not direct.getProjectileComponent().getCatchFire():
          break fire
    if direct.getProjectileComponent() != nil:
      if not direct.getProjectileComponent().getCatchFire():
        break fire
    let diff = cast[uint32](self.getLevel().getDifficulty())
    self.setOnFire(if 3'u32 < diff: 0'i32 else: int32(diff * 2))
  self.hurtDir = 0
  if fresh:
    self.getLevel().broadcastEntityEvent(self, EntityEvent(2), 0)
    self.markHurt()
    if not source.isEntitySource():
      let r = Math.random()
      self.hurtDir = float32(ftoi(r + r)) * 180.0'f32
    else:
      let e = source.getEntity()
      if knock:
        var dx = e.pos.x - self.pos.x
        var dz = e.pos.z - self.pos.z
        while not (float64(dz * dz + dx * dx) >= hurtMinDist):
          let a = Math.random()
          let b = Math.random()
          dx = (a - b) * 0.009999999776482582'f32
          let c = Math.random()
          let d = Math.random()
          dz = (c - d) * 0.009999999776482582'f32
        self.hurtDir = Math.RADDEG * arctan2(dz, dx) - self.rot.y
        self.knockback(e, damage, dx, dz, 1.0'f32)
      if e.hasCategory(EntityCategory(1)):
        self.setLastHurtByPlayer(Player(e))
      elif e.hasCategory(EntityCategory(2)):
        self.setLastHurtByMob(Mob(e))
  if ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue()) < 1 and
      not self.checkTotemDeathProtection(source):
    self.die(source)
    true
  else:
    res or fresh

proc actuallyHurt(self: Mob, damage: int32, source: EntityDamageSource, bypassArmor: bool) {.impl: "mob_actuallyHurt".} =
  if not self.isInvulnerableTo(source):
    var d = damage
    if not bypassArmor:
      d = self.getDamageAfterArmorAbsorb(source, d)
    let d2 = self.getDamageAfterMagicAbsorb(source, d)
    let absorb = self.getMutableAttribute(SharedAttributes.ABSORPTION)
    let rem = float32(d2) - absorb.getCurrentValue()
    let left = ftoi(maxss(0.0'f32, rem))
    absorb.addBuff(newInstantaneousAttributeBuff(float32(left - d2), AttributeBuffType(8)))
    if left != 0:
      self.getMutableAttribute(SharedAttributes.HEALTH).addBuff(
        newInstantaneousAttributeBuff(float32(-left), AttributeBuffType(9)))

proc playStepSound(self: Mob, pos: BlockPos, blockId: int32) {.impl: "mob_playStepSound".} =
  if not self.onLadder(false) or not self.canClimb():
    Entity_playStepSound(self, pos, blockId)
    return
  self.playSound(LevelSoundEvent(2), self.getAttachPos(EntityLocation(0)), int32(Block.mLadder.blockId.value))

proc knockback(self: Mob, source: Entity, damage: int32, dx: float32, dz: float32, power: float32) {.impl: "mob_knockback".} =
  let roll = nextFloat(self.random)
  if self.getAttribute(SharedAttributes.KNOCKBACK_RESISTANCE).getCurrentValue() <= roll:
    let p = power * 0.4'f32
    let sq = dz * dz + dx * dx
    var inv = cast[float32](0x5f3759df'i32 - ashr(cast[int32](sq), 1))
    inv = (1.5'f32 - sq * 0.5'f32 * inv * inv) * inv
    let vy = self.velocity.y * 0.5'f32 + 0.4'f32
    let vz = 0.5'f32 * self.velocity.z
    self.velocity.x = self.velocity.x * 0.5'f32 - dx * p * inv
    self.velocity.y = vy
    self.velocity.z = vz - p * dz * inv
    if 0.4'f32 < vy:
      self.velocity.y = 0.4

proc die(self: Mob, source: EntityDamageSource) {.impl: "mob_die".} =
  if self.unkf16:
    return
  self.unkf16 = true
  if self.getTransformationComponent() != nil:
    self.getTransformationComponent()[].transformIfAble()
  let killer = source.getEntity()
  if not killer.isNil:
    killer.killed(self)
  if not self.getLevel().isClientSide():
    var looting = 0'i32
    if not killer.isNil and killer.hasCategory(EntityCategory(2)):
      looting = EnchantUtils.getBestEnchantLevel(0xe, Mob(killer), EquipmentFilter(2))

    var loot: bool
    if self.hasCategory(EntityCategory(1)):
      loot = not self.getLevel().getGameRules().getBool("keepinventory")
    else:
      loot = self.getLevel().getGameRules().getBool("domobloot")
    if loot:
      self.resolveDeathLoot(not killer.isNil and killer.hasCategory(EntityCategory(1)), looting, source)
    self.dropLeash(true, false)
    self.dropContainer()
    self.dropBags()
    self.getLevel().broadcastEntityEvent(self, EntityEvent(3), 0)
  let last = self.getLastHurtByPlayer()
  if not killer.isNil and not last.isNil:
    last.sendEventPacket(newEventPacket(last, killer, self, source.getCause()))
  self.removeAllRiders(true, false)

proc resolveDeathLoot(self: Mob, killedByPlayer: bool, looting: int32, source: EntityDamageSource) {.impl: "mob_resolveDeathLoot".} =
  let table = if not self.lootDropped: self.getLootTable() else: self.getDefaultLootTable()
  if table != nil:
    var builder = initLootTableContextBuilder(self.getLevel())
    builder.withThisEntity(self)
    builder.withDeathSource(source)
    if killedByPlayer and not self.getLastHurtByPlayer().isNil:
      builder.withKillerPlayer(self.getLastHurtByPlayer())
      builder.withLuck(self.getLastHurtByPlayer().getLuck())
    var rnd: Random
    let seed = cast[uint32](self.unkd38)
    if seed == 0:
      rnd = self.random
    else:
      rnd.seed = seed
      rnd.mt[0] = seed
      var prev = seed
      for i in 1 ..< 398:
        prev = (prev shr 30 xor prev) * 0x6c078965'u32 + uint32(i)
        rnd.mt[i] = prev
      rnd.mti = 624
      rnd.haveNextNextGaussian = false
      rnd.nextNextGaussian = 0
      rnd.initedIdx = 398
    var context = builder.create()
    for item in table.getRandomItems(rnd, context):
      discard self.spawnAtLocation(item, 0'f32)
    self.lootDropped = true
  self.dropEquipment(source, looting)

proc playerTouch(self: Mob, player: Player) {.impl: "mob_playerTouch".} =
  Entity_playerTouch(self, player)
  self.setPersistent()

proc getEquipmentCount(self: Mob): int32 {.impl: "mob_getEquipmentCount".} =
  for i in 0 ..< 4:
    if not self.armor[i].isNull():
      inc result

proc causeFallDamage(self: Mob, distance: float32) {.impl: "mob_causeFallDamage".} =
  var amp = 0.0'f32
  let jump = self.getEffect(MobEffect.JUMP)
  if jump != nil:
    amp = float32(jump[].getAmplifier() + 1)
  let mult = self.getAttribute(SharedAttributes.FALL_DAMAGE).getCurrentValue()
  let dmg = ceil((-3.0'f32 - amp) + distance * mult)
  if 0.0'f32 < dmg:
    self.playSynchronizedSound(LevelSoundEvent(if not (dmg > 4.0'f32): 0x18 else: 0x17),
      self.getAttachPos(EntityLocation(0)), -1, false)
    let source = newEntityDamageSource(EntityDamageCause(5))
    discard self.hurt(source, ftoi(dmg), true, false)
    if not self.isSilent():
      let id = self.getRegion().getBlockID(floorI(self.pos.x),
        floorI((self.pos.y + -0.2'f32) - self.heightOffset), floorI(self.pos.z))
      self.playSynchronizedSound(LevelSoundEvent(8), self.getAttachPos(EntityLocation(0)),
        int32(id.value), false)

proc getEffect(self: Mob, effect: MobEffect): ptr MobEffectInstance {.impl: "mob_getEffect".} =
  let id = cast[uint32](effect.getId())
  if id < uint32(self.effects.len):
    if self.effects[id] != MobEffectInstance.NO_EFFECT:
      return addr self.effects[id]
  nil

proc getTravelType(self: Mob): MobTravelType {.impl: "mob_getTravelType".} =
  if self.isInWater():
    if not self.flyingPlayer():
      return MobTravelType(0)
  if self.isInLava():
    if not self.flyingPlayer():
      return MobTravelType(1)
  MobTravelType(if self.onGround: 2 else: 3)

proc calcMoveRelativeSpeed(self: Mob, travelType: MobTravelType): float32 {.impl: "mob_calcMoveRelativeSpeed".} =
  result = 0.019999999552965164'f32
  let kind = int32(travelType)
  if kind == 2:
    var bp = BlockPos(x: floorI(self.pos.x), y: floorI(self.aabb.min.y + -0.1'f32), z: floorI(self.pos.z))
    let region = self.getRegion()
    var blk = region.getBlock(bp)
    if blk.isType(Block.mAir):
      bp.y = bp.y - 1
      blk = region.getBlock(bp)
    let base = 0.546000063419342'f32
    var f = base
    if not blk.isType(Block.mAir):
      f = blk.calcGroundFriction(self, bp) * 0.9100000262260437'f32
    let r = base / f
    result = r * r * r * self.getSpeed()
  elif kind != 1:
    if kind == 0:
      var lvl = float32(EnchantUtils.getBestEnchantLevel(7, self, EquipmentFilter(3)))
      let maxLvl = float32(Enchant.mEnchants[7].getMaxLevel())
      let over = maxLvl < lvl
      lvl = maxss(lvl, 0.0'f32)
      if over:
        lvl = maxLvl
      if not self.onGround:
        lvl = lvl * 0.5'f32
      if 0.0'f32 < lvl:
        result = ((self.getSpeed() + -0.019999999552965164'f32) * lvl) / maxLvl + 0.019999999552965164'f32
    else:
      result = self.flightSpeed

proc getWaterSlowDown(self: Mob): float32 {.impl: "mob_getWaterSlowDown".} =
  0.8

proc travel(self: Mob, strafe: float32, forward: float32) {.impl: "mob_travel".} =
  var strafe = strafe
  var forward = forward
  if self.getLevel().isClientSide() and not self.hasType(EntityType(0x13f)) and
      not self.isControlledByLocalInstance():
    return
  if self.isImmobile():
    return
  block:
    let n = self.riders.len
    for i in 0 ..< n:
      if i >= self.riders.len:
        break
      let r = self.riders[i]
      r.setPreviousPosRot(r.pos, r.rot)
      self.positionRider(r, 0'f32)
  if self.navigation != nil and not self.navigation.travel(strafe, forward):
    return
  let seat = cast[uint32](self.getControllingSeat())
  let riderCount = uint32(self.riders.len)
  if riderCount != 0 and seat <= riderCount:
    if self.isWASDControlled():

      let rider = Mob(self.riders[seat].get)
      let yaw = self.rot.y
      var d = floatMod32(rider.rot.y - yaw, 360.0'f32)
      d = if d < 180.0'f32: d else: d + -360.0'f32
      d = if d < -180.0'f32: d + 360.0'f32 else: d
      var ad = abs(d)
      ad = minss(ad, 45.0'f32)
      var f = (45.0'f32 - ad) * 0.011111111380159855'f32
      f = maxss(f, 0.18000000715255737'f32)
      f = f * 0.699999988079071'f32
      var y2 = floatMod32(yaw, 360.0'f32)
      y2 = if y2 < 180.0'f32: y2 else: y2 + -360.0'f32
      y2 = if y2 < -180.0'f32: y2 + 360.0'f32 else: y2
      var d2 = floatMod32(d, 360.0'f32)
      d2 = if d2 < 180.0'f32: d2 else: -360.0'f32 + d2
      d2 = if d2 < -180.0'f32: 360.0'f32 + d2 else: d2
      let newYaw = d2 * f + y2
      self.rot.y = newYaw
      self.rotPrev.y = newYaw
      self.rot.x = rider.rot.x * 0.5'f32
      self.setRot(self.rot)
      self.yBodyRot = self.rot.y
      self.yHeadRot = self.rot.y
      strafe = 0.5'f32 * rider.xxa
      let fwd = rider.yya
      forward = if 0.0'f32 < fwd: fwd else: 0.25'f32 * fwd
      if self.onGround and zfEq(self.playerJumpScale, 0.0'f32) and self.isStanding() and
          not self.playerJumpPending:
        strafe = 0
        forward = 0
      if not (0.0'f32 >= self.playerJumpScale) and not self.jumping and self.onGround and self.canPowerJump():
        self.velocity.y = self.playerJumpScale *
          self.getMutableAttribute(SharedAttributes.JUMP_STRENGTH).getCurrentValue()
        let jump = self.getEffect(MobEffect.JUMP)
        if jump != nil:
          self.velocity.y = float32(jump[].getAmplifier() + 1) * 0.1'f32 + self.velocity.y
        self.jumping = true
        self.playSound(LevelSoundEvent(3), self.getAttachPos(EntityLocation(0)), -1)
        if not (0.0'f32 >= forward):
          let a = self.rot.y * 0.0055555556900799274'f32 * Math.PI * Math.mSinScale
          let cz = mthSin(ftoi(a + 16384.0'f32))
          self.velocity.x = mthSin(ftoi(a)) * -0.4000000059604645'f32 * self.playerJumpScale + self.velocity.x
          self.velocity.z = cz * 0.4'f32 * self.playerJumpScale + self.velocity.z
        self.playerJumpScale = 0
      self.footSize = 1.0625
      self.flightSpeed = self.getSpeed() * 0.1'f32
      self.setSpeed(self.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue())
  if self.isInWater():
    if not self.flyingPlayer():
      let speed = self.calcMoveRelativeSpeed(MobTravelType(0))
      let oldY = self.pos.y
      var slow = self.getWaterSlowDown()
      var lvl = float32(EnchantUtils.getBestEnchantLevel(7, self, EquipmentFilter(3)))
      let maxLvl = float32(Enchant.mEnchants[7].getMaxLevel())
      let over = maxLvl < lvl
      lvl = maxss(lvl, 0.0'f32)
      if over:
        lvl = maxLvl
      if not self.onGround:
        lvl = lvl * 0.5'f32
      if 0.0'f32 < lvl:
        slow = slow + (lvl * (0.546000063419342'f32 - slow)) / maxLvl
      self.moveRelative(strafe, forward, speed)
      self.move(self.velocity)
      self.velocity.x = self.velocity.x * slow
      let vy = self.velocity.y * 0.800000011920929'f32
      self.velocity.z = slow * self.velocity.z
      self.velocity.y = -0.019999999552965164'f32 + vy
      if not self.unkd8:
        return
      if self.isFree(Vec3(x: self.velocity.x, y: (oldY + 0.5800000429153442'f32 + vy) - self.pos.y,
          z: self.velocity.z)):
        self.velocity.y = 0.30000001192092896
      return
  if self.isInLava():
    if not self.flyingPlayer():
      let speed = self.calcMoveRelativeSpeed(MobTravelType(1))
      let oldY = self.pos.y
      self.moveRelative(strafe, forward, speed)
      self.move(self.velocity)
      self.velocity.x = self.velocity.x * 0.5'f32
      let vy = self.velocity.y * 0.5'f32
      self.velocity.z = 0.5'f32 * self.velocity.z
      self.velocity.y = -0.019999999552965164'f32 + vy
      if not self.unkd8:
        return
      if self.isFree(Vec3(x: self.velocity.x, y: (oldY + 0.5800000429153442'f32 + vy) - self.pos.y,
          z: self.velocity.z)):
        self.velocity.y = 0.30000001192092896
      return
  let speed = self.calcMoveRelativeSpeed(MobTravelType(if self.onGround: 2 else: 3))
  if self.getStatusFlag(EntityFlags(0x1e)):
    if not (-0.5'f32 >= self.velocity.y):
      self.fallDistance = 1.0
    let look = self.getViewVector(1.0'f32)
    let hsq = look.z * look.z + look.x * look.x
    var vx = self.velocity.x
    var vz = self.velocity.z
    let vx2 = vx * vx
    let vz2 = vz * vz
    let pitch = Math.mSinScale * (Math.DEGRAD * self.rot.x)
    var f4 = sqrt(look.y * look.y + hsq) * 2.5'f32
    f4 = minss(f4, 1.0'f32)
    let c = mthSin(ftoi(16384.0'f32 + pitch))
    f4 = f4 * c * c
    var vy = self.velocity.y + -0.07999999821186066'f32 + 0.05999999865889549'f32 * f4
    let hlen = sqrt(hsq)
    self.velocity.y = vy
    if 0.0'f32 < hlen and not (vy >= 0.0'f32):
      let t = f4 * -0.10000000149011612'f32 * vy
      vz = vz + t * look.z * (1.0'f32 / hlen)
      vx = vx + t * look.x * (1.0'f32 / hlen)
      self.velocity.x = vx
      vy = vy + t
      self.velocity.y = vy
      self.velocity.z = vz
    let hspeed = sqrt(vz2 + vx2)
    if not (Math.DEGRAD * self.rot.x >= 0.0'f32):
      let s = mthSin(ftoi(pitch))
      let t = 0.03999999910593033'f32 * (s * hspeed)
      vz = vz + (1.0'f32 / hlen) * (t * look.z)
      vx = vx + look.x * t * (1.0'f32 / hlen)
      self.velocity.x = vx
      vy = vy + s * hspeed * -0.12800000607967377'f32
      self.velocity.y = vy
      self.velocity.z = vz
    if 0.0'f32 < hlen:
      vz = vz + (hspeed * (look.z * (1.0'f32 / hlen)) - vz) * 0.10000000149011612'f32
      vx = vx + (hspeed * (look.x * (1.0'f32 / hlen)) - vx) * 0.10000000149011612'f32
      self.velocity.x = vx
      self.velocity.z = vz
    self.velocity.x = vx * 0.9900000095367432'f32
    self.velocity.y = vy * 0.9800000190734863'f32
    self.velocity.z = vz * 0.9900000095367432'f32
    self.move(self.velocity)
    if not self.unkd8:
      return
    if self.level.isClientSide():
      return
    let dmg = ftoi((hspeed - sqrt(self.velocity.z * self.velocity.z + self.velocity.x * self.velocity.x)) *
      10.0'f32 + -3.0'f32)
    if dmg < 1:
      return
    self.playSynchronizedSound(LevelSoundEvent(if dmg < 5: 0x18 else: 0x17),
      self.getAttachPos(EntityLocation(1)), -1, false)
    let source = newEntityDamageSource(EntityDamageCause(0x15))
    discard self.hurt(source, dmg, true, false)
    return
  self.moveRelative(strafe, forward, speed)
  var friction: float32
  if not self.onGround:
    friction = 0.9100000262260437
  else:
    let id = self.getRegion().getBlockID(floorI(self.pos.x), floorI(self.aabb.min.y + -0.1'f32),
      floorI(self.pos.z))
    if id.value == 0:
      friction = 0.546000063419342
    else:
      friction = Block.mBlocks[id.value].getFriction() * 0.9100000262260437'f32
  if (self.onLadder(true) and self.canClimb()) or self.isClimbing():
    self.fallDistance = 0
    if not (float64(self.velocity.y) >= -0.15):
      self.velocity.y = -0.15000000596046448
    if self.isSneaking() and self.velocity.y < 0.0'f32:
      self.velocity.y = 0
  self.move(self.velocity)
  if self.unkd8 and ((self.onLadder(true) and self.canClimb()) or self.isClimbing()):
    self.velocity.y = 0.20000000298023224
  block gravity:
    let lev = self.getEffect(MobEffect.LEVITATION)
    if lev != nil:
      self.velocity.y = (float32(lev[].getAmplifier() + 1) * 0.05'f32 - self.velocity.y) * 0.2'f32 +
        self.velocity.y
      if self.unkd5:
        break gravity
    else:
      if self.unkd5:
        break gravity
      self.velocity.y = self.velocity.y + -0.07999999821186066'f32
    self.velocity.y = self.velocity.y * 0.9800000190734863'f32
  self.applyFinalFriction(friction * self.unke8c)

proc getNavigation(self: Mob): PathNavigation {.impl: "mob_getNavigation".} =
  self.navigation

proc getXxa(self: Mob): float32 {.impl: "mob_getXxa".} =
  self.xxa

proc getYya(self: Mob): float32 {.impl: "mob_getYya".} =
  self.yya

proc isJumping(self: Mob): bool {.impl: "mob_isJumping".} =
  self.jumping

proc setJumping(self: Mob, value: bool) {.impl: "mob_setJumping".} =
  self.jumping = value

proc applyFinalFriction(self: Mob, friction: float32) {.impl: "mob_applyFinalFriction".} =
  self.velocity.x = self.velocity.x * friction
  self.velocity.z = friction * self.velocity.z

proc updateWalkAnim(self: Mob) {.impl: "mob_updateWalkAnim".} =
  self.walkAnimSpeedOld = self.walkAnimSpeed
  if not self.isRiding():
    var scale = self.unke78
    if self.isOnFire() or self.hurtTime != 0:
      scale = scale * 1.5'f32
    if not self.onGround and not (0.0'f32 >= self.velocity.y):
      scale = scale * 0.3499999940395355'f32
    let dz = self.pos.z - self.posOld.z
    let dx = self.pos.x - self.posOld.x
    var d = sqrt(dz * dz + dx * dx) * 4.0'f32
    if zfEq(d, 0.0'f32):
      d = abs(self.yBodyRot - self.yBodyRotOld) * 0.05'f32
      d = minss(d, 0.5'f32)
    d = minss(d, 1.0'f32)
    let s = (d * scale - self.walkAnimSpeed) * 0.4'f32 + self.walkAnimSpeed
    self.walkAnimSpeed = s
    self.unkd30 = s + self.unkd30
  else:
    self.walkAnimSpeedOld = 0
    self.walkAnimSpeed = 0

proc isShootable(self: Mob): bool {.impl: "mob_isShootable".} =
  true

proc onBorn(self: Mob, father: Mob, mother: Mob) {.impl: "mob_onBorn".} =
  discard

proc onLove(self: Mob) {.impl: "mob_onLove".} =
  discard

proc addAdditionalSaveData(self: Mob, tag: CompoundTag) {.impl: "mob_addAdditionalSaveData".} =
  Entity_addAdditionalSaveData(self, tag)
  tag.put("Armor", self.saveArmor())
  tag.put("Offhand", self.saveOffhand())
  tag.putShort("HurtTime", cast[int16](uint16(self.hurtTime and 0xffff)))
  tag.putShort("DeathTime", cast[int16](uint16(self.deathTime and 0xffff)))
  tag.putShort("AttackTime", cast[int16](uint16(self.attackTime and 0xffff)))
  tag.putBoolean("Persistent", self.persistent)
  tag.putInt64("TargetID", self.targetID.id)
  tag.putBoolean("hasBoundOrigin", self.boundOriginSet)
  tag.putInt("boundX", self.boundOrigin.x)
  tag.putInt("boundY", self.boundOrigin.y)
  tag.putInt("boundZ", self.boundOrigin.z)
  tag.putInt64("LeasherID", self.getLeashHolder().id)
  tag.put("Attributes", SharedAttributes.saveAttributes(addr self.attributes[]))
  var active = false
  for i in 0 ..< self.effects.len:
    if self.effects[i] != MobEffectInstance.NO_EFFECT:
      active = true
      break
  if active:
    let list = newListTag()
    for i in 0 ..< self.effects.len:
      if self.effects[i] != MobEffectInstance.NO_EFFECT:
        list.add self.effects[i].save()
    tag.put("ActiveEffects", list)
  if self.useNewAi():
    tag.putFloat("BodyRot", self.yBodyRot)
  if self.wantsJockey:
    tag.putBoolean("WantsToBeJockey", true)

proc saveArmor(self: Mob): ListTag {.impl: "mob_saveArmor".} =
  result = newListTag()
  for i in 0 ..< 4:
    result.add self.armor[i].save()

proc saveOffhand(self: Mob): ListTag {.impl: "mob_saveOffhand".} =
  result = newListTag()
  result.add self.hand[1].save()

proc hasAnyEffects(self: Mob): bool {.impl: "mob_hasAnyEffects".} =
  for i in 0 ..< self.effects.len:
    if self.effects[i] != MobEffectInstance.NO_EFFECT:
      return true
  false

proc readAdditionalSaveData(self: Mob, tag: CompoundTag) {.impl: "mob_readAdditionalSaveData".} =
  Entity_readAdditionalSaveData(self, tag)
  for inst in self.attributes.instances.values:
    inst.resetToDefaultValue()
  if tag.contains("Offhand", TagType(9)):
    self.loadOffhand(tag.getList("Offhand"))
  if tag.contains("Health"):
    let h = tag.getShort("Health")
    self.getMutableAttribute(SharedAttributes.HEALTH).serializationSetValue(float32(int32(h)), 2,
      3.4028234663852886e+38'f32)
  if tag.contains("Armor", TagType(9)):
    self.loadArmor(tag.getList("Armor"))
  self.hurtTime = int32(tag.getShort("HurtTime"))
  self.deathTime = int32(tag.getShort("DeathTime"))
  self.attackTime = int32(tag.getShort("AttackTime"))
  self.persistent = tag.getBoolean("Persistent")
  self.targetID = EntityUniqueID(id: tag.getInt64("TargetID"))
  self.boundOriginSet = tag.getBoolean("hasBoundOrigin")
  self.boundOrigin.x = tag.getInt("boundX")
  self.boundOrigin.y = tag.getInt("boundY")
  self.boundOrigin.z = tag.getInt("boundZ")
  let leasher = tag.getInt64("LeasherID")
  if leasher != 0:
    self.setLeashHolder(EntityUniqueID(id: leasher))
  if tag.contains("Attributes", TagType(9)):
    SharedAttributes.loadAttributes(addr self.attributes[], tag.getList("Attributes"))
  self.verifyAttributes()
  if tag.contains("ActiveEffects", TagType(9)):
    let list = tag.getList("ActiveEffects")
    if 0 < list.size():
      var i = 0'i32
      while true:
        var effect = MobEffectInstance.load(CompoundTag(list.get(i)))
        self.addEffect(effect)
        inc i
        if not (i < list.size()):
          break
  tryLoadComponent(self.description.breathable != nil, self.breathableComponent,
    newBreathableComponent(self), tag)
  tryLoadComponent(self.description.breedable != nil, self.breedableComponent,
    newBreedableComponent(self), tag)
  if self.useNewAi():
    let r = tag.getFloat("BodyRot")
    self.yBodyRotOld = r
    self.yBodyRot = r
  if tag.getBoolean("WantsToBeJockey"):
    self.wantsJockey = true

proc loadOffhand(self: Mob, list: ListTag) {.impl: "mob_loadOffhand".} =
  if list != nil:
    let t = list.get(0)
    if int32(t.getId()) == 10:
      self.hand[1].load(CompoundTag(t))

proc serializationSetHealth(self: Mob, health: int32) {.impl: "mob_serializationSetHealth".} =
  self.getMutableAttribute(SharedAttributes.HEALTH).serializationSetValue(float32(health), 2,
    3.4028234663852886e+38'f32)

proc loadArmor(self: Mob, list: ListTag) {.impl: "mob_loadArmor".} =
  if list != nil:
    let size = list.size()
    let n = if size < 5: size else: 4'i32
    for i in 0'i32 ..< n:
      let t = list.get(i)
      if int32(t.getId()) == 10:
        self.armor[i].load(CompoundTag(t))

proc verifyAttributes(self: Mob) {.impl: "mob_verifyAttributes".} =
  for attr in self.description.attributes:
    let inst = self.attributes[].getMutableInstance(attr.name)
    if inst != nil and zfEq(inst.getMaxValue(), 3.4028234663852886e+38'f32):
      let v = attr.max
      if zfNe(v, 3.4028234663852886e+38'f32):
        inst.setDefaultValue(v, 1)
        if v < inst.getCurrentValue():
          inst.setDefaultValue(v, 2)

proc animateHurt(self: Mob) {.impl: "mob_animateHurt".} =
  self.hurtDuration = 10
  self.hurtTime = 10
  self.hurtDir = 0

proc isAlive(self: Mob): bool {.impl: "mob_isAlive".} =
  if not self.isRemoved():
    0 < ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue())
  else:
    false

proc applyRidingRotationLimits(self: Mob) {.impl: "mob_applyRidingRotationLimits".} =
  if not self.ride.isNil:
    if self.enforceRiderRotationLimit():
      let yaw = self.rot.y
      var d = floatMod32(90.0'f32 + yaw, 360.0'f32)
      d = if d < 180.0'f32: d else: -360.0'f32 + d
      d = if d < -180.0'f32: 360.0'f32 + d else: d
      let lim = self.riderRotLimit
      if not (d > lim):
        if not (d >= -lim):
          self.rot.y = (yaw - lim) - d
      else:
        self.rot.y = (lim + yaw) - d
      self.yBodyRot = self.riderLockedBodyRot

proc aiStep(self: Mob) {.impl: "mob_aiStep".} =
  block daylight:
    if self.unkd21 and not self.fireImmune:
      if (self.getLevel().getCurrentTick().t and 1) != 0:
        if self.getRegion().getDimension2().isDay():
          if not self.isInWaterOrRain():
            if not self.getLevel().isClientSide():
              let darken = self.getRegion().getDimension2().getSkyDarken()
              let br = self.getBrightness(1.0'f32)
              let p = self.getPos()
              let check = Vec3(x: p.x, y: p.y + 0.25'f32, z: p.z)
              if 0.5'f32 < br - float32(darken.value) / float32(Brightness.MAX.value):
                if not self.isOnFire():
                  if self.getRegion().canSeeSky(initBlockPos(check)):
                    let helmet = self.getArmor(ArmorSlot(0))
                    if helmet.valid and helmet.item != nil:
                      if not helmet[].isNull():
                        break daylight
                    self.setOnFire(8)
  if self.unk185:
    if self.isInWaterOrRain():
      discard self.hurt(newEntityDamageSource(EntityDamageCause(9)), 1, true, false)
  if not self.isImmobile():
    if not self.getLevel().isClientSide():
      if not self.useNewAi():
        if self.useNewAi():
          self.setSpeed(self.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue())
        self.updateAi()
        if not self.ride.isNil:
          if self.enforceRiderRotationLimit():
            let yaw = self.rot.y
            var d = floatMod32(90.0'f32 + yaw, 360.0'f32)
            d = if d < 180.0'f32: d else: -360.0'f32 + d
            d = if d < -180.0'f32: 360.0'f32 + d else: d
            let lim = self.riderRotLimit
            if not (d > lim):
              if not (d >= -lim):
                self.rot.y = (yaw - lim) - d
            else:
              self.rot.y = (lim + yaw) - d
            self.yBodyRot = self.riderLockedBodyRot
        self.yHeadRot = self.rot.y
      else:
        self.newServerAiStep()
  else:
    self.jumping = false
    self.xxa = 0
    self.yya = 0
    self.yRotA = 0
    self.velocity.z = 0
    self.velocity.y = 0
    self.velocity.x = 0
  let jumpDuration = self.entityData.getInt8(10)
  if self.unkd34 < int32(jumpDuration):
    self.unkd34 = self.unkd34 + 1
  elif jumpDuration != 0:
    self.endJump()
  if 0 < self.unked4:
    self.unked4 = self.unked4 - 1
  let inWater = self.isInWater()
  let inLava = self.isInLava()
  if not self.isRiding():
    if not self.jumping:
      self.unked4 = 0
    else:
      var boost = 0.03999999910593033'f32
      if self.jumpVelRedux:
        self.jumpVelRedux = false
        boost = 0.02800000086426735
      if (inWater and not self.isSwimmer()) or inLava:
        self.velocity.y = boost + self.velocity.y
      elif self.onGround and self.unked4 == 0:
        self.jumpFromGround()
        self.unked4 = 10
    self.xxa = self.xxa * 0.9800000190734863'f32
    self.yya = 0.9800000190734863'f32 * self.yya
    self.yRotA = self.yRotA * 0.8999999761581421'f32
    self.updateGliding()
    self.travel(self.xxa, self.yya)
    self.pushEntities()
  if self.getStatusFlag(EntityFlags(0x28)):
    let color = cast[uint32](self.entityData.getInt(0x4d))
    let r = float32((color shr 16) and 0xff) * 0.003921568859368563'f32
    let g = float32((color shr 8) and 0xff) * 0.003921568859368563'f32
    let b = float32(color and 0xff) * 0.003921568859368563'f32
    let a = float32(color shr 24) * 0.003921568859368563'f32

    let ang = (mthSin(ftoi(0.6661999821662903'f32 * Math.mSinScale + 16384.0'f32)) * 0.25'f32 +
      Math.DEGRAD * self.yBodyRot) * Math.mSinScale
    let dx = float64(mthSin(ftoi(16384.0'f32 + ang))) * 0.6
    let dz = float64(mthSin(ftoi(ang))) * 0.6
    let p1 = Vec3(x: float32(float64(self.pos.x) + dx), y: self.aabb.max.y, z: float32(float64(self.pos.z) + dz))
    let first = self.level.addParticle(ParticleType(0x1a), p1, Vec3.ZERO, 0)
    if first != nil:
      first.color = Color(r: r, g: g, b: b, a: a)
    let p2 = Vec3(x: float32(float64(self.pos.x) - dx), y: self.aabb.max.y, z: float32(float64(self.pos.z) - dz))
    let second = self.level.addParticle(ParticleType(0x1a), p2, Vec3.ZERO, 0)
    if second != nil:
      second.color = Color(r: r, g: g, b: b, a: a)

proc updateGliding(self: Mob) {.impl: "mob_updateGliding".} =
  if self.getLevel().isClientSide():
    var keep = false
    if self.getStatusFlag(EntityFlags(0x1e)):
      if not self.onGround and not self.isRiding() and not self.isInWater():
        if not self.armor[1].isNull():
          if ArmorItem.isFlyEnabled(self.armor[1]):
            keep = true
            if (self.glidingTicks + 1) mod 20 == 0:
              self.armor[1].hurtAndBreak(1, self)
              self.level.getPacketSender().send(newMobArmorEquipmentPacket(self))
    self.setStatusFlag(EntityFlags(0x1e), keep)

proc updateAi(self: Mob) {.impl: "mob_updateAi".} =
  self.noActionTime = self.noActionTime + 1
  let nearest = self.getDimension().getNearestPlayer(self, -1.0'f32)
  if not nearest.isNil:
    let far = self.removeWhenFarAway()
    let p = nearest.getPos()
    let dz = p.z - self.pos.z
    let dx = p.x - self.pos.x
    let dy = p.y - self.pos.y
    let d = dz * dz + dx * dx + dy * dy
    if far and 4900.0'f32 < d:
      self.remove()
    if far and 1024.0'f32 < d:
      if 600 < self.noActionTime:
        if self.random.genrand_int32() mod 800 == 0:
          self.remove()
    else:
      self.noActionTime = 0
  self.xxa = 0
  self.yya = 0
  if not (nextFloat(self.random) >= 0.019999999552965164'f32):
    let near = self.getDimension().getNearestPlayer(self, 8.0'f32)
    if near.isNil:
      self.yRotA = (nextFloat(self.random) + -0.5'f32) * 20.0'f32
    else:
      self.lookingAtID = near.getUniqueID()
      self.unkd18 = cast[int32](self.random.genrand_int32() mod 20) + 10
  if self.lookingAtID.id == -1:
    var v: float32
    if 0.05'f32 <= nextFloat(self.random):
      v = self.yRotA
    else:
      v = (nextFloat(self.random) + -0.5'f32) * 20.0'f32
      self.yRotA = v
    self.rot.y = v + self.rot.y
    self.rot.x = self.unke88
  else:
    let e = self.getLevel().fetchEntity(self.lookingAtID, false)
    self.lookingAtID = EntityUniqueID(id: -1)
    if not e.isNil:
      self.lookAt(e, 10.0'f32, self.getMaxHeadXRot())
      let t = self.unkd18
      self.unkd18 = t - 1
      if 0 < t and not e.isRemoved() and not (e.distanceToSqr(self) > 64.0'f32):
        self.lookingAtID = e.getUniqueID()
  let inWater = self.isInWater()
  let inLava = self.isInLava()
  if (inWater or inLava) and self.unkd20:
    if not self.isSwimmer():
      self.jumping = not (nextFloat(self.random) >= 0.800000011920929'f32)

proc checkDespawn(self: Mob, nearest: Mob) {.impl: "mob_checkDespawn".} =
  if not nearest.isNil:
    let far = self.removeWhenFarAway()
    let p = nearest.getPos()
    let dz = p.z - self.pos.z
    let dx = p.x - self.pos.x
    let dy = p.y - self.pos.y
    let d = dz * dz + dx * dx + dy * dy
    if far and 4900.0'f32 < d:
      self.remove()
    if far and 1024.0'f32 < d:
      if 600 < self.noActionTime:
        if self.random.genrand_int32() mod 800 == 0:
          self.remove()
    else:
      self.noActionTime = 0

proc newServerAiStep(self: Mob) {.impl: "mob_newServerAiStep".} =
  self.noActionTime = self.noActionTime + 1
  self.checkDespawn()
  self.sensing.seen.clear()
  self.sensing.unseen.clear()
  self.targetSelector.tick()
  self.goalSelector.tick()
  if self.navigation != nil:
    self.navigation.tick()
  self.serverAiMobStep()
  if self.moveControl != nil:
    self.moveControl.tick()
  self.lookControl.tick()
  if self.jumpControl != nil:
    self.jumpControl.tick()
  self.unkd7 = self.onGround
  if self.tradeableComponent != nil:
    self.tradeableComponent.newServerAiStep()

proc checkDespawn(self: Mob) {.impl: "mob_checkDespawnV2".} =
  let nearest = self.getDimension().getNearestPlayer(self, -1.0'f32)
  if not nearest.isNil:
    let far = self.removeWhenFarAway()
    let p = nearest.getPos()
    let dz = p.z - self.pos.z
    let dx = p.x - self.pos.x
    let dy = p.y - self.pos.y
    let d = dz * dz + dx * dx + dy * dy
    if far and 4900.0'f32 < d:
      self.remove()
    if far and 1024.0'f32 < d:
      if 600 < self.noActionTime:
        if self.random.genrand_int32() mod 800 == 0:
          self.remove()
    else:
      self.noActionTime = 0

proc serverAiMobStep(self: Mob) {.impl: "mob_serverAiMobStep".} =
  discard

proc isImmobile(self: Mob): bool {.impl: "mob_isImmobile".} =
  if self.immobile:
    return true
  if 0 < ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue()):
    self.getStatusFlag(EntityFlags(0x10))
  else:
    true

proc jumpFromGround(self: Mob) {.impl: "mob_jumpFromGround".} =
  self.velocity.y = self.getJumpPower()
  let jump = self.getEffect(MobEffect.JUMP)
  if jump != nil:
    self.velocity.y = float32(jump[].getAmplifier() + 1) * 0.1'f32 + self.velocity.y
  if self.isSprinting():
    let a = Math.DEGRAD * self.rot.y * Math.mSinScale
    self.velocity.x = self.velocity.x - mthSin(ftoi(a)) * 0.2'f32
    self.velocity.z = 0.2'f32 * mthSin(ftoi(a + 16384.0'f32)) + self.velocity.z
  if not self.isSilent():
    let id = self.getRegion().getBlockID(self.getBlockOnPos())
    self.playSound(LevelSoundEvent(3), self.getAttachPos(EntityLocation(0)), int32(id.value))

proc stopRiding(self: Mob, exitFromRider: bool, switchingRides: bool) {.impl: "mob_stopRiding".} =
  self.riderRotLimit = 181.0
  Entity_stopRiding(self, exitFromRider, switchingRides)

proc canPickUpLoot(self: Mob, item: ItemInstance): bool {.impl: "mob_canPickUpLoot".} =
  if self.shareableComponent == nil:
    false
  else:
    0 < self.shareableComponent[].wantsMore(item)

proc pickUpItem(self: Mob, item: ItemEntity) {.impl: "mob_pickUpItem".} =
  achievementsOnMobPickup(self, item)
  if self.containerComponent != nil:
    self.containerComponent.container.addItem(item.item)
    if item.item.count == 0:
      item.remove()

proc removeWhenFarAway(self: Mob): bool {.impl: "mob_removeWhenFarAway".} =
  not self.persistent

proc isPersistent(self: Mob): bool {.impl: "mob_isPersistent".} =
  self.persistent

proc getMaxHeadXRot(self: Mob): float32 {.impl: "mob_getMaxHeadXRot".} =
  40.0

proc lookAt(self: Mob, target: Entity, yMax: float32, xMax: float32) {.impl: "mob_lookAt".} =
  let dx = target.pos.x - self.pos.x
  let dz = target.pos.z - self.pos.z
  let y = self.pos.y
  var dy: float32
  if not target.hasCategory(EntityCategory(2)):
    let c = (target.aabb.max.y + target.aabb.min.y) * 0.5'f32
    dy = (c - y) - self.getHeadHeight()
  else:
    let h = self.getHeadHeight()
    let ty = target.pos.y
    dy = ((y + h) - ty) - target.getHeadHeight()
  let k = 1.0 / float64(Math.PI)
  let yaw = float32(arctan2(float64(dz), float64(dx)) * 180.0 * k) + -90.0'f32
  let pitch = float32(180.0 * arctan2(float64(dy), float64(sqrt(dz * dz + dx * dx))) * k)
  let curPitch = self.rot.x
  var d = floatMod32(pitch - curPitch, 360.0'f32)
  d = if d < 180.0'f32: d else: d + -360.0'f32
  d = if d < -180.0'f32: d + 360.0'f32 else: d
  var r = maxss(-xMax, minss(d, xMax))
  self.rot.x = -(r + curPitch)
  let curYaw = self.rot.y
  d = floatMod32(yaw - curYaw, 360.0'f32)
  d = if d < 180.0'f32: d else: -360.0'f32 + d
  d = if d < -180.0'f32: 360.0'f32 + d else: d
  r = maxss(-yMax, minss(d, yMax))
  self.rot.y = r + curYaw

proc isLookingAtAnEntity(self: Mob): bool {.impl: "mob_isLookingAtAnEntity".} =
  self.lookingAtID.id != -1

proc checkSpawnRules(self: Mob, fromSpawner: bool): bool {.impl: "mob_checkSpawnRules".} =
  let region = self.getRegion()
  let p = Vec3(x: self.pos.x, y: self.aabb.min.y, z: self.pos.z)
  if region.containsAnySolidBlocking(self.aabb):
    false
  elif region.containsAnyLiquid(self.aabb):
    false
  else:
    if not self.fireImmune:
      let bp = initBlockPos(p)
      if self.getRegion().getBlockID(BlockPos(x: bp.x, y: bp.y -% 1, z: bp.z)).value ==
          Block.mMagmaBlock.blockId.value:
        return false
    0.0'f32 <= self.getWalkTargetValue(initBlockPos(p))

proc checkSpawnObstruction(self: Mob): bool {.impl: "mob_checkSpawnObstruction".} =
  if not self.getRegion().isUnobstructedByEntities(self.aabb, nil):
    false
  else:
    self.getRegion().fetchAABBs(self.aabb, true)[].len == 0

proc outOfWorld(self: Mob) {.impl: "mob_outOfWorld".} =
  self.fallDistance = 0
  discard self.hurt(newEntityDamageSource(EntityDamageCause(0xc)), 4, true, false)

proc getAttackAnim(self: Mob, alpha: float32): float32 {.impl: "mob_getAttackAnim".} =
  var d = self.attackAnim - self.attackAnimOld
  if d < 0:
    d += 1.0
  d * alpha + self.attackAnimOld

proc performRangedAttack(self: Mob, target: Entity, power: float32) {.impl: "mob_performRangedAttack".} =
  discard

proc handleEntityEvent(self: Mob, event: EntityEvent, data: int32) {.impl: "mob_handleEntityEvent".} =
  case int32(event)
  of 2:
    self.invulnerableTime = 20
    self.hurtDuration = 10
    self.hurtTime = 10
    self.hurtDir = 0
    let wet = self.getRegion().getMaterial(initBlockPos(self.getAttachPos(EntityLocation(3)))).isType(MaterialType(5))
    self.playSound(LevelSoundEvent(0x10 or (if wet: 1 else: 0)), self.getAttachPos(EntityLocation(3)), -1)
  of 3:
    let wet = self.getRegion().getMaterial(initBlockPos(self.getAttachPos(EntityLocation(3)))).isType(MaterialType(5))
    self.playSound(LevelSoundEvent(0xd + (if wet: 1 else: 0)), self.getAttachPos(EntityLocation(3)), -1)
    self.getMutableAttribute(SharedAttributes.HEALTH).resetToMinValue()
  of 4:
    self.swing()
  of 0x12:
    if ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue()) < 1:
      self.getMutableAttribute(SharedAttributes.HEALTH).resetToMaxValue()
      self.deathTime = 0
  of 0x40:
    MinecraftEventing.fireEventCaravanChanged(self, data)
  of 0x41:
    discard self.consumeTotem()
  else:
    Entity_handleEntityEvent(self, event, data)

proc getCarriedItem(self: Mob): ptr ItemInstance {.impl: "mob_getCarriedItem".} =
  addr self.hand[0]

proc setCarriedItem(self: Mob, item: ItemInstance) {.impl: "mob_setCarriedItem".} =
  discard self.hand[0].assign(item)

proc getItemUseDuration(self: Mob): int32 {.impl: "mob_getItemUseDuration".} =
  0

proc getItemUseStartupProgress(self: Mob): float32 {.impl: "mob_getItemUseStartupProgress".} =
  0

proc getItemUseIntervalProgress(self: Mob): float32 {.impl: "mob_getItemUseIntervalProgress".} =
  0

proc setYya(self: Mob, value: float32) {.impl: "mob_setYya".} =
  self.yya = value

proc getSpeed(self: Mob): float32 {.impl: "mob_getSpeed".} =
  if not self.useNewAi():
    self.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()
  else:
    self.speed

proc setSpeed(self: Mob, value: float32) {.impl: "mob_setSpeed".} =
  self.speed = value
  self.yya = value

proc getYHeadRot(self: Mob): float32 {.impl: "mob_getYHeadRot".} =
  self.yHeadRot

proc setYHeadRot(self: Mob, value: float32) {.impl: "mob_setYHeadRot".} =
  self.yHeadRot = value
  self.yHeadRotOld = value

proc setRiderLockedBodyRot(self: Mob, value: float32) {.impl: "mob_setRiderLockedBodyRot".} =
  self.riderLockedBodyRot = value

proc setRiderRotLimit(self: Mob, value: float32) {.impl: "mob_setRiderRotLimit".} =
  self.riderRotLimit = value

proc getGlidingTicks(self: Mob): int32 {.impl: "mob_getGlidingTicks".} =
  self.glidingTicks

proc setWantsToBeJockey(self: Mob, value: bool) {.impl: "mob_setWantsToBeJockey".} =
  self.wantsJockey = value

proc wantsToBeJockey(self: Mob): bool {.impl: "mob_wantsToBeJockey".} =
  self.wantsJockey

proc setJumpVelRedux(self: Mob, value: bool) {.impl: "mob_setJumpVelRedux".} =
  self.jumpVelRedux = value

proc getJumpPower(self: Mob): float32 {.impl: "mob_getJumpPower".} =
  if self.jumpControl == nil:
    0.41999998688697815'f32
  else:
    self.jumpControl.getJumpPower()

proc setSprinting(self: Mob, value: bool) {.impl: "mob_setSprinting".} =
  self.setStatusFlag(EntityFlags(3), value)
  let speed = self.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED)
  if speed != nil:
    if value:
      if speed.hasModifier(SharedModifiers.SPRINTING_BOOST):
        return
      speed.addModifier(SharedModifiers.SPRINTING_BOOST)
    else:
      if not speed.hasModifier(SharedModifiers.SPRINTING_BOOST):
        return
      speed.removeModifier(SharedModifiers.SPRINTING_BOOST)

proc setSpeedModifier(self: Mob, value: float32) {.impl: "mob_setSpeedModifier".} =
  if self.navigation != nil:
    self.navigation.setSpeed(value)
  if self.moveControl != nil:
    self.moveControl.setSpeedModifier(value)

proc isSprinting(self: Mob): bool {.impl: "mob_isSprinting".} =
  self.getStatusFlag(EntityFlags(3))

proc doSprintParticleEffect(self: Mob) {.impl: "mob_doSprintParticleEffect".} =
  let bp = BlockPos(x: floorI(self.pos.x), y: floorI((self.pos.y + -0.2'f32) - self.heightOffset),
                    z: floorI(self.pos.z))
  let fb = self.getRegion().getBlockAndData(bp)
  if Block.mBlocks[fb.id.value] != nil and
      BlockGraphics.mBlocks[Block.mBlocks[fb.id.value].blockId.value] != nil:
    if int32(BlockGraphics.mBlocks[Block.mBlocks[fb.id.value].blockId.value].getBlockShape()) != -1:
      let px = self.pos.x
      let fx = nextFloat(self.getLevel().getRandom()) + -0.5'f32
      let w = self.width
      let pz = self.pos.z
      let y = self.aabb.min.y + 0.1'f32
      let fz = nextFloat(self.getLevel().getRandom())
      let w2 = self.width
      let dir = Vec3(x: self.velocity.x * -4.0'f32, y: 0.15, z: -4.0'f32 * self.velocity.z)
      let p = Vec3(x: fx * w + px, y: y, z: (fz + -0.5'f32) * w2 + pz)
      discard self.getLevel().addTerrainParticle(p, dir, int32(fb.id.value) or (int32(fb.data) shl 8), bp)

proc useNewAi(self: Mob): bool {.impl: "mob_useNewAi".} =
  true

proc getCurrentSwingDuration(self: Mob): int32 {.impl: "mob_getCurrentSwingDuration".} =
  let haste = self.getEffect(MobEffect.DIG_SPEED)
  if haste != nil:
    return 5 - haste[].getAmplifier()
  let fatigue = self.getEffect(MobEffect.DIG_SLOWDOWN)
  if fatigue != nil:
    return fatigue[].getAmplifier() *% 2 +% 8
  6

proc updateAttackAnim(self: Mob) {.impl: "mob_updateAttackAnim".} =
  let duration = self.getCurrentSwingDuration()
  var t = 0'i32
  if not self.swinging:
    self.swingTime = 0
  else:
    inc self.swingTime
    if self.swingTime < duration:
      t = self.swingTime
    else:
      self.swingTime = 0
      self.swinging = false
  self.attackAnim = float32(t) / float32(duration)

proc swing(self: Mob) {.impl: "mob_swing".} =
  if not self.swinging or self.swingTime >= self.getCurrentSwingDuration() div 2 or
      self.swingTime < 0:
    self.swingTime = -1
    self.swinging = true

proc ate(self: Mob) {.impl: "mob_ate".} =
  discard

proc isSneaking(self: Mob): bool {.impl: "mob_isSneaking".} =
  self.getStatusFlag(EntityFlags(1))

proc isSleeping(self: Mob): bool {.impl: "mob_isSleeping".} =
  false

proc setSneaking(self: Mob, value: bool) {.impl: "mob_setSneaking".} =
  self.setStatusFlag(EntityFlags(1), value)

proc getDamageAfterArmorAbsorb(self: Mob, source: EntityDamageSource, damage: int32): int32 {.impl: "mob_getDamageAfterArmorAbsorb".} =
  let cause = int32(source.getCause())
  if cause in [0'i32, 0xe, 0xd, 0xc, 9, 7, 5, 4]:
    return damage
  let v = (25 - self.getArmorValue()) *% damage +% self.unkecc
  self.hurtArmor(damage)
  self.unkecc = v mod 25
  v div 25

proc getDamageAfterMagicAbsorb(self: Mob, source: EntityDamageSource, damage: int32): int32 {.impl: "mob_getDamageAfterMagicAbsorb".} =
  let res = self.getEffect(MobEffect.DAMAGE_RESISTANCE)
  if res == nil:
    return damage
  let v = (res[].getAmplifier() *% -5 +% 20) *% damage +% self.unkecc
  self.unkecc = v mod 25
  v div 25

proc getItemSlot(self: Mob, slot: EquipmentSlot): ptr ItemInstance {.impl: "mob_getItemSlot".} =
  let s = int32(slot)
  if s < 2:
    return addr self.hand[s]
  if cast[uint32](s - 2) > 3:
    return addr ItemInstance.EMPTY_ITEM
  addr self.armor[s - 2]

proc setItemSlot(self: Mob, slot: EquipmentSlot, item: var ItemInstance): bool {.impl: "mob_setItemSlot".} =
  let s = int32(slot)
  if s < 2:
    discard self.hand[s].assign(item)
    return true
  let idx = cast[uint32](s - 2)
  if 3 < idx:
    return false
  if not item.isNull():
    if not item.isArmorItem():
      if s != 2:
        return false
    else:
      let want = cast[uint32](ArmorItem.getSlotForItem(item))
      if s != 2 and want != idx:
        return false
  discard self.armor[idx].assign(item)
  true

proc getArmorValue(self: Mob): int32 {.impl: "mob_getArmorValue".} =
  for i in 0 ..< 4:
    if self.armor[i].isArmorItem():
      result = result + ArmorItem(self.armor[i].item).defense

proc getArmorCoverPercentage(self: Mob): float32 {.impl: "mob_getArmorCoverPercentage".} =
  var n = 0'i32
  for i in 0 ..< 4:
    if not self.armor[i].isNull():
      inc n
  float32(n) * 0.25'f32

proc getArmor(self: Mob, slot: ArmorSlot): ptr ItemInstance {.impl: "mob_getArmor".} =
  addr self.armor[int32(slot)]

proc getAllArmor(self: Mob): seq[ptr ItemInstance] {.impl: "mob_getAllArmor".} =
  for i in 0 ..< 4:
    if self.armor[i].valid and self.armor[i].item != nil:
      if not self.armor[i].isNull():
        result.add addr self.armor[i]

proc getAllHand(self: Mob): seq[ptr ItemInstance] {.impl: "mob_getAllHand".} =
  for i in 0 ..< 2:
    if self.hand[i].valid and self.hand[i].item != nil:
      if not self.hand[i].isNull():
        result.add addr self.hand[i]

proc getAllEquipment(self: Mob): seq[ptr ItemInstance] {.impl: "mob_getAllEquipment".} =
  for i in 0 ..< 2:
    if self.hand[i].valid and self.hand[i].item != nil:
      if not self.hand[i].isNull():
        result.add addr self.hand[i]
  for i in 0 ..< 4:
    if self.armor[i].valid and self.armor[i].item != nil:
      if not self.armor[i].isNull():
        result.add addr self.armor[i]

proc setArmor(self: Mob, slot: ArmorSlot, item: ItemInstance) {.impl: "mob_setArmor".} =
  discard self.armor[int32(slot)].assign(item)

proc hurtArmor(self: Mob, damage: int32) {.impl: "mob_hurtArmor".} =
  var d = damage div 4
  if d < 1:
    d = 1
  for i in 0 ..< 4:
    if self.armor[i].isArmorItem():
      if ArmorItem.isDamageable(self.armor[i]):
        self.armor[i].hurtAndBreak(d, self)

proc getArmorTypeHash(self: Mob): int32 {.impl: "mob_getArmorTypeHash".} =
  let leather = int32(Item.mHelmet_leather.id)
  let id0 = self.armor[0].getId()
  let e0 = self.armor[0].isEnchanted()
  let id1 = self.armor[1].getId()
  let e1 = self.armor[1].isEnchanted()
  let id2 = self.armor[2].getId()
  let e2 = self.armor[2].isEnchanted()
  let id3 = self.armor[3].getId()
  let e3 = self.armor[3].isEnchanted()
  id3 *% 0x8000 +% (-0x100 - leather) *% 0x8421 +% id2 *% 0x400 +% id1 *% 0x20 +%
    (if e0: 0'i32 else: 0x200000'i32) +% id0 +% (if e1: 0'i32 else: 0x400000'i32) +%
    (if e2: 0'i32 else: 0x800000'i32) +% (if e3: 0'i32 else: 0x1000000'i32)

proc setOnFire(self: Mob, seconds: int32) {.impl: "mob_setOnFire".} =
  let prot = EnchantUtils.getTotalProtectionLevels(1, self)
  let v = ftoi(float32(seconds *% 20) * (float32(prot) * -0.15000000596046448'f32 + 1.0'f32))
  self.onFire = if self.onFire < v: v else: self.onFire

proc sendInventory(self: Mob) {.impl: "mob_sendInventory".} =
  var items = newSeq[ItemInstance](4)
  for i in 0 ..< 4:
    if not self.armor[i].valid:
      construct(items[i])
    else:
      discard items[i].assign(self.armor[i])
  let packet = ContainerSetContentPacket(unk4: 2, unk8: 1, containerId: 0x78,
    targetId: self.getUniqueID(), items: items)
  self.getLevelConst().getPacketSender().send(packet)

proc getExperienceReward(self: Mob): int32 {.impl: "mob_getExperienceReward".} =
  0

proc containerChanged(self: Mob, slot: int32) {.impl: "mob_containerChanged".} =
  if self.equippableComponent != nil and self.containerComponent != nil:
    let size = self.containerComponent.container.getContainerSize()
    let equipSlots = self.getEquipSlots()
    if -1 < slot and slot < size and slot < equipSlots:
      let it = self.containerComponent.container.getItem(slot)
      self.equippableComponent.onItemChanged(uint32(slot), it.item)
  self.updateEquipment()
  var shift = 0'i32
  if self.equippableComponent != nil:
    shift = if self.equippableComponent.getSlot(0).len == 0: 1 else: 0
  if not self.hasRuntimeID():
    return
  var event: int32
  if shift + slot == 1:
    if not self.getRegion().getLevel2().isClientSide():
      self.getLevel().getPacketSender().send(newMobArmorEquipmentPacket(self))
    let chest = self.getArmor(ArmorSlot(1))
    if not chest.valid:
      return
    if chest.item == nil:
      return
    if chest[].isNull():
      return
    event = 0x24
  else:
    if shift + slot != 0:
      return
    if not self.hasSaddle():
      return
    event = 0x23
  self.playSynchronizedSound(LevelSoundEvent(event), self.getAttachPos(EntityLocation(1)), -1, false)

proc updateEquipment(self: Mob) {.impl: "mob_updateEquipment".} =
  if self.containerComponent != nil:
    let size = self.containerComponent.container.getContainerSize()
    let equipSlots = self.getEquipSlots()
    var idx = 0'i32
    if self.equippableComponent != nil:
      let filled = self.equippableComponent.getSlot(0).len != 0
      if 0 < size and 0 < equipSlots and filled:
        let saddle = self.containerComponent.container.getItem(0)
        self.setSaddle(saddle.getId() == int32(Item.mSaddle.id))
        idx = 1
    if idx < equipSlots and idx < size:
      self.setArmor(ArmorSlot(1), self.containerComponent.container.getItem(idx))

proc clearEquipment(self: Mob): int32 {.impl: "mob_clearEquipment".} =
  for i in 0 ..< 4:
    if not self.armor[i].isNull():
      var empty: ItemInstance
      construct(empty)
      self.armor[i] = empty
      inc result
  for i in 0 ..< 2:
    if not self.hand[i].isNull():
      var empty: ItemInstance
      construct(empty)
      self.hand[i] = empty
      inc result

proc dropEquipment(self: Mob, source: EntityDamageSource, looting: int32) {.impl: "mob_dropEquipment".} =
  let direct = source.getDamagingEntity()
  let byPlayer = not direct.isNil and EntityClassTree.isInstanceOf(direct, EntityType(0x13f))
  let bonus = float32(looting) * 0.009999999776482582'f32
  for slot in 0'i32 ..< 12'i32:
    var item: ItemInstance
    if slot < 2:
      item = initItemInstance(self.hand[slot])
    elif slot < 6:
      item = initItemInstance(self.armor[slot - 2])
    else:
      item = initItemInstance(ItemInstance.EMPTY_ITEM)
    if not item.isNull():
      var chance = 0.0'f32
      if slot < 2:
        chance = self.handDropChance[slot]
      elif slot < 6:
        chance = self.armorDropChance[slot - 2]
      let killer = source.getDamagingEntity()
      if not killer.isNil:
        if EntityClassTree.isMob(EntityType(killer.getEntityTypeId())):
          if EnchantUtils.hasEnchant(0xe, Mob(killer).getCarriedItem()[]):
            chance = chance + float32(EnchantUtils.getEnchantLevel(0xe, Mob(killer).getCarriedItem()[])) *
              0.009999999776482582'f32
      var clearSlot = true
      if (1.0'f32 < chance or byPlayer) and not (nextFloat(self.random) - bonus >= chance):
        if not (chance > 1.0'f32) and item.isDamageableItem():
          var m = item.getMaxDamage() - 25
          if m < 1:
            m = 1
          let a = self.random.genrand_int32() mod cast[uint32](m)
          let maxDamage = item.getMaxDamage()
          var b = 0'u32
          if a + 1 != 0:
            b = self.random.genrand_int32() mod (a + 1)
          let d = maxDamage - cast[int32](b)
          var v = 1'i32
          if d != 0 and cast[int32](b) <= maxDamage:
            v = d
          if m < d:
            v = m
          item.setAuxValue(cast[int16](uint16(v and 0xffff)))
        clearSlot = self.spawnAtLocation(item, 0'f32) != nil
      if clearSlot:
        var empty = initItemInstance(ItemInstance.EMPTY_ITEM)
        discard self.setItemSlot(EquipmentSlot(slot), empty)

proc getItemInHandIcon(self: Mob, item: ptr ItemInstance, layer: int32): TextureUVCoordinateSet {.impl: "mob_getItemInHandIcon".} =
  let frame = item.item.getAnimationFrameFor(self)
  item[].getIcon(frame, false)[]

proc canBeControlledByRider(self: Mob): bool {.impl: "mob_canBeControlledByRider".} =
  false

proc leaveCaravan(self: Mob) {.impl: "mob_leaveCaravan".} =
  let head = self.getLevel().fetchEntity(self.caravanHeadID, false)
  if not head.isNil:
    if head.hasCategory(EntityCategory(2)):
      Mob(head).caravanTailID = EntityUniqueID(id: -1)
      let first = self.getFirstCaravanHead()
      let level = self.getLevel()
      level.broadcastEntityEvent(first, EntityEvent(0x40), caravanLength(first))
  self.caravanHeadID = EntityUniqueID(id: -1)

proc getFirstCaravanHead(self: Mob): Mob {.impl: "mob_getFirstCaravanHead".} =
  let head = self.getLevel().fetchEntity(self.caravanHeadID, false)
  if not head.isNil:
    if head.hasCategory(EntityCategory(2)):
      return Mob(head).getFirstCaravanHead()
  self

proc getCaravanSize(self: Mob): int32 {.impl: "mob_getCaravanSize".} =
  caravanLength(self)

proc joinCaravan(self: Mob, head: Mob) {.impl: "mob_joinCaravan".} =
  self.caravanHeadID = head.getUniqueID()
  head.caravanTailID = self.getUniqueID()
  let first = self.getFirstCaravanHead()
  let level = self.getLevel()
  level.broadcastEntityEvent(first, EntityEvent(0x40), caravanLength(first))

proc hasCaravanTail(self: Mob): bool {.impl: "mob_hasCaravanTail".} =
  not self.getLevelConst().fetchEntity(self.caravanTailID, false).isNil

proc inCaravan(self: Mob): bool {.impl: "mob_inCaravan".} =
  not self.getLevelConst().fetchEntity(self.caravanHeadID, false).isNil

proc getCaravanHead(self: Mob): EntityUniqueID {.impl: "mob_getCaravanHead".} =
  self.caravanHeadID

proc rideTick(self: Mob) {.impl: "mob_rideTick".} =
  Entity_rideTick(self)
  self.unke98 = self.unke9c
  self.unke9c = 0
  self.fallDistance = 0

proc getLookControl(self: Mob): LookControl {.impl: "mob_getLookControl".} =
  self.lookControl

proc getMoveControl(self: Mob): MoveControl {.impl: "mob_getMoveControl".} =
  self.moveControl

proc getJumpControl(self: Mob): JumpControl {.impl: "mob_getJumpControl".} =
  self.jumpControl

proc getSensing(self: Mob): ref Sensing {.impl: "mob_getSensing".} =
  self.sensing

proc getLastHurtByMob(self: Mob): Mob {.impl: "mob_getLastHurtByMob".} =
  if self.lastHurtByMobID.id != -1:
    let m = self.getLevel().getMob(self.lastHurtByMobID)
    if not m.isNil:
      return m
  self.lastHurtByMobID = EntityUniqueID(id: -1)
  nil

proc updateMobId(self: Mob, id: var EntityUniqueID): Mob {.impl: "mob_updateMobId".} =
  if id.id != -1:
    let m = self.getLevel().getMob(id)
    if not m.isNil:
      return m
  id = EntityUniqueID(id: -1)
  nil

proc setLastHurtByMob(self: Mob, mob: Mob) {.impl: "mob_setLastHurtByMob".} =
  if mob.isNil:
    self.lastHurtByMobID = EntityUniqueID(id: -1)
    self.lastHurtByMobTimestamp = 0
  else:
    if mob.isTame():
      if not mob.getPlayerOwner().isNil:
        self.lastHurtByPlayerID = EntityUniqueID(id: -1)
        self.unkd04 = 100
        self.setPersistent()
    self.lastHurtByMobID = mob.getUniqueID()
    self.lastHurtByMobTimestamp = 60

proc getLastHurtByPlayer(self: Mob): Player {.impl: "mob_getLastHurtByPlayer".} =
  if self.lastHurtByPlayerID.id != -1:
    let p = self.getLevel().getPlayer(self.lastHurtByPlayerID)
    if not p.isNil:
      return p
  self.lastHurtByPlayerID = EntityUniqueID(id: -1)
  nil

proc setLastHurtByPlayer(self: Mob, player: Player) {.impl: "mob_setLastHurtByPlayer".} =
  if player.isNil:
    if self.lastHurtByPlayerID.id == self.lastHurtByMobID.id:
      self.setLastHurtByMob(nil)
    self.lastHurtByPlayerID = EntityUniqueID(id: -1)
    self.unkd04 = 0
  else:
    self.lastHurtByPlayerID = player.getUniqueID()
    self.unkd04 = 100
    self.setPersistent()
    self.setLastHurtByMob(player)
    if self.description != nil and self.description.onHurtByPlayer != nil:
      var params: VariantParameterList
      self.initParams(params)
      discard self.description[].executeTrigger(self, self.description.onHurtByPlayer.trigger, params)

proc setLastHurtMob(self: Mob, target: Entity) {.impl: "mob_setLastHurtMob".} =
  if target.hasCategory(EntityCategory(2)):
    self.lastHurtMobID = target.getUniqueID()
  self.lastHurtMobTimestamp = self.tickCount

proc getLastHurtMobTimestamp(self: Mob): int32 {.impl: "mob_getLastHurtMobTimestamp".} =
  self.lastHurtMobTimestamp

proc getLastHurtByMobTimestamp(self: Mob): int32 {.impl: "mob_getLastHurtByMobTimestamp".} =
  self.lastHurtByMobTimestamp

proc getLastHurtMob(self: Mob): Mob {.impl: "mob_getLastHurtMob".} =
  if self.lastHurtMobID.id != -1:
    let m = self.getLevel().getMob(self.lastHurtMobID)
    if not m.isNil:
      return m
  self.lastHurtMobID = EntityUniqueID(id: -1)
  nil

proc canAttack(self: Mob, target: Entity, allowInvulnerable: bool): bool {.impl: "mob_canAttack".} =
  if target.isNil:
    false
  else:
    not EntityClassTree.isInstanceOf(target, EntityType(0xb29))

proc isAlliedTo(self: Mob, other: Mob): bool {.impl: "mob_isAlliedTo".} =
  false

proc doHurtTarget(self: Mob, target: Entity): bool {.impl: "mob_doHurtTarget".} =
  self.swing()
  self.getLevel().broadcastEntityEvent(self, EntityEvent(4), 0)
  var dmg = ftoi(self.getAttribute(SharedAttributes.ATTACK_DAMAGE).getCurrentValue())
  if target.hasCategory(EntityCategory(2)):
    self.setLastHurtMob(target)
    let bonus = self.getMeleeWeaponDamageBonus(Mob(target))
    let kb = self.getMeleeKnockbackBonus()
    if not (0 >= kb):
      if not (self.getAttribute(SharedAttributes.KNOCKBACK_RESISTANCE).getCurrentValue() >= 1.0'f32):
        let a = self.rot.y * 0.0055555556900799274'f32 * Math.PI * Math.mSinScale
        target.push(Vec3(x: -0.5'f32 * float32(kb) * mthSin(ftoi(a)), y: 0.1,
                         z: float32(kb) * 0.5'f32 * mthSin(ftoi(a + 16384.0'f32))))
      self.velocity.x = self.velocity.x * 0.6'f32
      self.velocity.z = 0.6'f32 * self.velocity.z
    dmg = dmg + bonus
    EnchantUtils.doPostDamageEffects(Mob(target), self)
  let source = newEntityDamageByEntitySource(self, EntityDamageCause(2))
  target.hurt(source, dmg, true, false)

proc pushEntities(self: Mob) {.impl: "mob_pushEntities".} =
  let player: Mob = if self.hasCategory(EntityCategory(1)): self else: nil
  if player.isNil or not player.isSleeping():
    let list = self.getRegion().getEntities(self, self.aabb.grow(Vec3(x: 0.2, y: 0, z: 0.2)))
    let noPush = not player.isNil and not player.unkf14
    let rideEnt = self.getLevel().fetchEntity(self.rideID, false)
    var found = false
    var i = 0
    while i < list[].len:
      let e = list[][i]
      if not e.hasCategory(EntityCategory(1)):
        if cast[pointer](rideEnt) == cast[pointer](self):
          if e.isPushable():
            discard e.hasCategory(EntityCategory(0x400))
          found = found or cast[pointer](e) == cast[pointer](self)
        else:
          if e.isPushable():
            let special = e.hasCategory(EntityCategory(0x400))
            if cast[pointer](rideEnt) != cast[pointer](e) and not special:
              if noPush:
                e.push(self, true)
              else:
                var selfOnly = true
                if player.isNil or not e.hasCategory(EntityCategory(0x10)):
                  selfOnly = not self.isPushable()
                e.push(self, selfOnly)
          found = found or cast[pointer](e) == cast[pointer](rideEnt)
      inc i
    var near = found
    if not player.isNil and not rideEnt.isNil and not found:
      if self.aabb.grow(Vec3(x: 0.5, y: 1.0, z: 0.5)).intersects(rideEnt.aabb):
        near = true
    if not rideEnt.isNil and not near:
      self.rideID = EntityUniqueID(id: -1)

proc shouldDespawn(self: Mob): bool {.impl: "mob_shouldDespawn".} =
  not self.persistent

proc removeEffectNoUpdate(self: Mob, id: int32) {.impl: "mob_removeEffectNoUpdate".} =
  if id < int32(self.effects.len) and id >= 0:
    self.effects[id] = MobEffectInstance.NO_EFFECT

proc getActiveEffectCount(self: Mob): int32 {.impl: "mob_getActiveEffectCount".} =
  for i in 0 ..< self.effects.len:
    if self.effects[i] != MobEffectInstance.NO_EFFECT:
      inc result

proc removeEffectParticles(self: Mob) {.impl: "mob_removeEffectParticles".} =
  self.entityData.setByte(9, 0)
  self.entityData.setInt(8, 0)

proc canBeAffected(self: Mob, effect: MobEffectInstance): bool {.impl: "mob_canBeAffected".} =
  if not self.isAlive():
    return false
  if not self.hasFamily("undead"):
    return true
  let id = effect.getId()
  if id != MobEffect.REGENERATION.getId():
    return id != MobEffect.POISON.getId()
  false

proc canBeAffectedByArrow(self: Mob, effect: MobEffectInstance): bool {.impl: "mob_canBeAffectedByArrow".} =
  self.canBeAffected(effect)

proc updateInvisibilityStatus(self: Mob) {.impl: "mob_updateInvisibilityStatus".} =
  var active = false
  for i in 0 ..< self.effects.len:
    if self.effects[i] != MobEffectInstance.NO_EFFECT:
      active = true
      break
  var invisible = false
  if not active:
    self.entityData.setByte(9, 0)
    self.entityData.setInt(8, 0)
    self.setStatusFlag(EntityFlags(0xe), true)
  else:
    let color = MobEffectInstance.getColorValue(self.effects)
    let ambient = MobEffectInstance.areAllEffectsAmbient(self.effects)
    self.entityData.setByte(9, int8(ambient))
    self.entityData.setInt(8, color.toARGB())
    invisible = self.getEffect(MobEffect.INVISIBILITY) != nil
    self.setStatusFlag(EntityFlags(0xe), not invisible)
  self.setStatusFlag(EntityFlags(5), invisible)
  self.entityData.markDirty(self.entityData.get(9))
  self.entityData.markDirty(self.entityData.get(8))

proc onEffectAdded(self: Mob, effect: var MobEffectInstance) {.impl: "mob_onEffectAdded".} =
  self.effectsDirty = true
  if self.level != nil:
    if not self.getLevel().isClientSide():
      if effect.getId() != MobEffectInstance.NO_EFFECT.getId():
        effect.applyEffects(self)
  if effect.getId() == MobEffect.FIRE_RESISTANCE.getId() and not self.unk174:
    self.fireImmune = true
  if self.level != nil:
    if not self.getLevel().isClientSide():
      if effect.getId() == MobEffect.LEVITATION.getId():
        let packet = MobEffectPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(),
          duration: effect.getDuration(), eventId: 1, effectId: effect.getId(),
          amplifier: effect.getAmplifier(), showParticles: effect.isEffectVisible())
        self.getLevel().getPacketSender().send(packet)

proc onEffectUpdated(self: Mob, effect: MobEffectInstance) {.impl: "mob_onEffectUpdated".} =
  self.effectsDirty = true
  if not self.getLevel().isClientSide():
    effect.removeEffects(self)
    effect.applyEffects(self)
  if self.level != nil:
    if not self.getLevel().isClientSide():
      if effect.getId() == MobEffect.LEVITATION.getId():
        let packet = MobEffectPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(),
          duration: effect.getDuration(), eventId: 2, effectId: effect.getId(),
          amplifier: effect.getAmplifier(), showParticles: effect.isEffectVisible())
        self.getLevel().getPacketSender().send(packet)

proc onEffectRemoved(self: Mob, effect: var MobEffectInstance) {.impl: "mob_onEffectRemoved".} =
  self.effectsDirty = true
  if not self.getLevel().isClientSide():
    effect.removeEffects(self)
  if effect.getId() == MobEffect.FIRE_RESISTANCE.getId() and not self.unk174:
    self.fireImmune = false
  if self.level != nil:
    if not self.getLevel().isClientSide():
      if effect.getId() == MobEffect.LEVITATION.getId():
        let packet = MobEffectPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(),
          duration: 0, eventId: 3, effectId: effect.getId(), amplifier: 0, showParticles: false)
        self.getLevel().getPacketSender().send(packet)

proc getAllEffects(self: Mob): var seq[MobEffectInstance] {.impl: "mob_getAllEffects".} =
  self.effects

proc teleportTo(self: Mob, pos: Vec3, a2: int32, a3: int32) {.impl: "mob_teleportTo".} =
  Entity_teleportTo(self, pos, 0, 1)
  self.interpolator.stop()

proc setSpawnMethod(self: Mob, spawnMethod: MobSpawnMethod) {.impl: "mob_setSpawnMethod".} =
  self.spawnMethod = spawnMethod

proc getSpawnMethod(self: Mob): MobSpawnMethod {.impl: "mob_getSpawnMethod".} =
  self.spawnMethod

proc canExistWhenDisallowMob(self: Mob): bool {.impl: "mob_canExistWhenDisallowMob".} =
  int32(self.spawnMethod) == 2

proc attackAnimation(self: Mob, target: Entity, distance: float32) {.impl: "mob_attackAnimation".} =
  if distance < 2.0'f32 and self.attackTime < 1 and self.aabb.min.y < target.aabb.max.y and
      not (target.aabb.min.y >= self.aabb.max.y):
    self.attackTime = self.getAttackTime()

proc getAttackTime(self: Mob): int32 {.impl: "mob_getAttackTime".} =
  20

proc getWalkTargetValue(self: Mob, pos: BlockPos): float32 {.impl: "mob_getWalkTargetValue".} =
  0

proc getNoActionTime(self: Mob): int32 {.impl: "mob_getNoActionTime".} =
  self.noActionTime

proc onPlayerJump(self: Mob, power: int32) {.impl: "mob_onPlayerJump".} =
  var p = 0'i32
  if power >= 0:
    self.playerJumpPending = true
    self.setStanding(true)
    p = power
    if power > 89:
      self.playerJumpScale = 1.0
      return
  self.playerJumpScale = float32(p) * 0.004444444552063942'f32 + 0.4'f32

proc getMutableAttribute(self: Mob, attribute: Attribute): AttributeInstance {.impl: "mob_getMutableAttribute".} =
  self.attributes[].getMutableInstance(attribute)

proc getAttribute(self: Mob, attribute: Attribute): AttributeInstance {.impl: "mob_getAttribute".} =
  self.attributes[].getInstance(attribute)

proc hasAttributeBuff(self: Mob, buffType: AttributeBuffType): bool {.impl: "mob_hasAttributeBuff".} =
  for inst in self.attributes.instances.values:
    for buff in inst.getBuffs():
      if int32(buff.getType()) == int32(buffType):
        return true
  false

proc getMaxHealth(self: Mob): int32 {.impl: "mob_getMaxHealth".} =
  ftoi(self.getAttribute(SharedAttributes.HEALTH).getMaxValue())

proc buildDebugInfo(self: Mob, text: var string) {.impl: "mob_buildDebugInfo".} =
  if self.description != nil:
    text.add self.description.identifier.id
    text.add "\n"
  let speed = self.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()
  let health = ftoi(self.getAttribute(SharedAttributes.HEALTH).getCurrentValue())
  let maxHealth = ftoi(self.getAttribute(SharedAttributes.HEALTH).getMaxValue())
  text.add Util.format("Health: %d/%d\n", [fmtArg(health), fmtArg(maxHealth)])
  text.add Util.format("Speed: %f\n", [fmtArg(speed)])
  self.goalSelector.buildDebugInfo(text)

proc getYRotA(self: Mob): float32 {.impl: "mob_getYRotA".} =
  self.yRotA

proc setYRotA(self: Mob, value: float32) {.impl: "mob_setYRotA".} =
  self.yRotA = value

proc incrementArrowCount(self: Mob, count: int32) {.impl: "mob_incrementArrowCount".} =
  self.arrowCount += count

proc setSurfaceMob(self: Mob, value: bool) {.impl: "mob_setSurfaceMob".} =
  self.surfaceMob = value

proc canAddRider(self: Mob, rider: Entity): bool {.impl: "mob_canAddRider".} =
  if self.getRideableComponent() == nil:
    self.getLevelConst().isClientSide()
  else:
    self.getRideableComponent()[].canAddRider(rider)

proc addSpeedBonus(self: Mob, id: MceUUID, name: string, amount: float32) {.impl: "mob_addSpeedBonus".} =
  discard self.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).removeModifier(id)
  self.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).addModifier(
    newAttributeModifier(id, name, amount, 2, 2, true))

proc removeSpeedBonus(self: Mob, id: MceUUID) {.impl: "mob_removeSpeedBonus".} =
  discard self.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).removeModifier(id)

proc getFlightSpeed(self: Mob): float32 {.impl: "mob_getFlightSpeed".} =
  self.flightSpeed

proc setFlightSpeed(self: Mob, value: float32) {.impl: "mob_setFlightSpeed".} =
  self.flightSpeed = value

proc onPlayerDimensionChanged(self: Mob, player: Player, dimension: DimensionId) {.impl: "mob_onPlayerDimensionChanged".} =
  self.goalSelector.onPlayerDimensionChanged(player, dimension)

proc canBePulledIntoVehicle(self: Mob): bool {.impl: "mob_canBePulledIntoVehicle".} =
  true

proc getInterpolatedBodyRot(self: Mob, alpha: float32): float32 {.impl: "mob_getInterpolatedBodyRot".} =
  let old = self.yBodyRotOld
  var d = floatMod32(self.yBodyRot - old, 360.0'f32)
  d = if d < 180.0'f32: d else: -360.0'f32 + d
  d = if d < -180.0'f32: 360.0'f32 + d else: d
  d * alpha + old

proc dropContainer(self: Mob) {.impl: "mob_dropContainer".} =
  if not self.getRegion().getLevel2().isClientSide() and self.containerComponent != nil and
      self.containerComponent.container != nil:
    if not self.containerComponent.isPrivate():
      let n = self.containerComponent.container.getContainerSize()
      for i in 0'i32 ..< n:
        let it = self.containerComponent.container.getItem(i)
        if it.valid and it.item != nil:
          if not it.isNull() and self.spawnAtLocation(it, 0'f32) != nil:
            self.containerComponent.container.setItem(i, ItemInstance.EMPTY_ITEM)

proc dropBags(self: Mob) {.impl: "mob_dropBags".} =
  if not self.getRegion().getLevel2().isClientSide() and self.isChested():
    if self.containerComponent != nil:
      self.containerComponent.container.dropContents(self.getRegion(), self.getPos(), true)
    var chest: ItemInstance
    construct(chest, Block.mChest)
    discard self.spawnAtLocation(chest, 1.0'f32)

proc endJump(self: Mob) {.impl: "mob_endJump".} =
  self.unkd34 = 0
  self.setJumpDuration(0)
  self.jumping = false

proc removeRider(self: Mob, rider: Entity, exitFromRider: bool) {.impl: "mob_removeRider".} =
  let wasLocal = self.isControlledByLocalInstance()
  Entity_removeRider(self, rider, exitFromRider)
  if wasLocal and not self.isControlledByLocalInstance():
    self.endJump()

proc canPowerJump(self: Mob): bool {.impl: "mob_canPowerJump".} =
  if not Entity_canPowerJump(self):
    false
  else:
    self.getAttribute(SharedAttributes.JUMP_STRENGTH).getAttribute() != nil
