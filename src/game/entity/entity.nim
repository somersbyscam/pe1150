import gamemath
import api
import "entityutil"
import "entitytypes"

template same(a, b: Entity): bool =
  cast[pointer](a) == cast[pointer](b)

const
  zeroVec3 = Vec3(x: 0, y: 0, z: 0)
  zeroVec2 = Vec2(x: 0, y: 0)
  invalidID = EntityUniqueID(id: -1)

proc flag(self: Entity, n: int): bool =
  let item = self.entityData.find(0)
  if item == nil:
    return false
  (cast[uint64](DataItemInt64(item).data) and (1'u64 shl n)) != 0

proc setFlag(self: Entity, n: int, value: bool) =
  let item = DataItemInt64(self.entityData.get(0))
  let old = cast[uint64](item.data)
  let bit = 1'u64 shl n
  if value:
    item.data = cast[int64](old or bit)
    if (old and bit) != 0:
      return
  else:
    item.data = cast[int64](old and not bit)
    if (old and bit) == 0:
      return
  self.entityData.markDirty(self.entityData.get(0))

const
  ruleDestructive = "allowdestructiveobjects"
  mthPi = 3.1415927410125732'f32
  mthDegRad = 0.01745329238474369'f32
  mthSinScale = 10430.3779296875'f32

proc mthSinIdx(i: int32): float32 =
  Math.mSin[i and 0xffff]

proc ensureActionQueue(self: Entity) =
  if self.actionQueue == nil:
    new(self.actionQueue)
    construct(self.actionQueue[])

proc gaussianParticle(self: Entity, kind: ParticleType) =
  let g = self.random.nextGaussianVec3()
  let dir = Vec3(x: g.x * 0.019999999552965164'f32, y: g.y * 0.019999999552965164'f32,
                 z: g.z * 0.019999999552965164'f32)
  let px = self.pos.x
  let fx = nextFloat(self.random)
  let w = self.width
  let py = self.pos.y
  let fy = nextFloat(self.random)
  let pz = self.pos.z
  let h = self.height
  let fz = nextFloat(self.random)
  let p = Vec3(x: (px - w) + (fx + fx) * w, y: fy * h + (py + 0.5'f32),
               z: (pz - self.width) + (fz + fz) * self.width)
  discard self.level.addParticle(kind, p, dir, 0)

proc initFields(self: Entity) =
  self.initMethod = EntityInitializationMethod(0)
  self.dimensionId = DimensionId(3)
  self.added = false
  self.uniqueID = invalidID
  self.pos = zeroVec3
  self.posOld = zeroVec3
  self.posPrev = zeroVec3
  self.velocity = zeroVec3
  self.rot = zeroVec2
  self.rotPrev = zeroVec2
  self.unk88 = zeroVec2
  self.chunkPos = ChunkPos(x: 0, z: 0)
  self.region = nil
  self.unk9c = zeroVec3
  self.categories = 0
  construct(self.entityData)
  self.sentPacketData = nil
  self.unkc0 = zeroVec3
  self.unkcc = 1.0
  self.unkd0 = 0
  self.insideBlockId = BlockID(value: 0)
  self.fallDistance = 0
  self.unkf4 = 0
  self.unkf8 = 0.25
  self.unkfc = 1.0
  construct(self.aabb)
  self.width = 0.6
  self.height = 1.8
  self.unk154 = 1
  self.unk164 = true
  self.unk170 = true
  self.unk180 = -1
  self.portalBlockPos = BlockPos.MAX
  self.rideID = invalidID
  self.unk1e0 = 1.0
  construct(self.random)
  self.unkbb8 = invalidID
  self.targetID = invalidID
  self.restrictRadius = -1.0
  self.restrictCenter = BlockPos(x: 0, y: 0, z: 0)
  self.lovePartnerID = invalidID
  self.runtimeID = EntityRuntimeID(id: 0)
  self.hurtColor = Color(r: 1.0, g: 0.0, b: 0.0, a: 0.6)
  construct(self.definitionList, self.definitions)

proc defineSynchedData(self: Entity) =
  template d: untyped = self.entityData
  d.defineInt(2, 0)
  d.defineInt(0x2c, 0)
  d.defineInt64(0, 0)
  d.defineShort(7, 300)
  d.defineShort(0x2b, 300)
  d.defineString(4, "")
  d.defineInt64(5, -1)
  d.defineInt(1, 1)
  d.defineFloat(0x27, 1.0)
  d.defineByte(3, 0)
  d.defineByte(0x2d, 0)
  d.defineInt(0x2e, 0)
  d.defineInt(0x2f, 0)
  d.defineFloat(0x36, 0.8)
  d.defineFloat(0x37, 1.8)
  d.defineByte(0x46, 0)
  d.defineString(0x47, "")
  d.defineString(0x48, "")
  d.defineByte(0x49, 1)
  d.defineByte(0x16, 0)
  d.defineInt(0x4b, 0)
  d.defineInt(0x4c, 0)
  d.defineVec3(0x39, zeroVec3)
  d.defineByte(0x3a, 0)
  d.defineFloat(0x3b, 0)
  d.defineFloat(0x3c, 0)
  d.defineInt(0x4d, 0)
  d.defineByte(0x4a, 0)
  d.defineInt(0x4e, -1)

proc canSeeInvisible(self: Entity): bool {.impl: "entity_canSeeInvisible".} =
  false

proc killed(self: Entity, victim: Entity) {.impl: "entity_killed".} =
  discard

proc isLeashableType(self: Entity): bool {.impl: "entity_isLeashableType".} =
  false

proc setAuxValue(self: Entity, value: int32) {.impl: "entity_setAuxValue".} =
  discard

proc getDefaultLootTable(self: Entity): LootTable {.impl: "entity_getDefaultLootTable".} =
  nil

proc reloadHardcoded(self: Entity, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "entity_reloadHardcoded".} =
  discard

proc onBounceStarted(self: Entity, pos: BlockPos, fullBlock: FullBlock) {.impl: "entity_onBounceStarted".} =
  discard

proc construct(self: Entity, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "entity_construct".} =
  self.level = nil
  self.definitions = definitions
  self.initFields()
  self.defineSynchedData()
  self.setBaseDefinition(identifier.getCanonicalName(), true, true)

proc setBaseDefinition(self: Entity, name: string, clearStack: bool, update: bool) {.impl: "entity_setBaseDefinition".} =
  var def = self.definitions.tryGetDefinition(name)
  if def.def != nil:
    var stack = self.definitionList.getDefinitionStack()
    self.definitionList.clearDefinitions()
    if clearStack:
      stack.setLen(0)
    if stack.len == 0:
      stack.add((true, def))
    else:
      stack[0] = (true, def)
    self.definitionList.setDefinitionStack(stack)
    if update:
      self.description = self.definitionList.getDescription(true)

proc construct(self: Entity, level: Level) {.impl: "entity_constructV2".} =
  self.level = level
  self.definitions = level.getEntityDefinitions()
  self.initFields()
  self.defineSynchedData()
  self.setBaseDefinition(GlobalScope.entityTypeToString(EntityType(0x13f), EntityTypeNamespaceRules(1)), true, true)
  self.velocity = zeroVec3

proc construct(self: Entity, region: BlockSource, name: string) {.impl: "entity_constructV3".} =
  self.level = region.getLevel2()
  self.definitions = region.getLevel2().getEntityDefinitions()
  self.initFields()
  self.region = region
  self.dimensionId = region.getDimensionId()
  self.defineSynchedData()
  self.setBaseDefinition(name, true, true)

proc setRegion(self: Entity, region: BlockSource) {.impl: "entity_setRegion".} =
  self.region = region
  self.dimensionId = region.getDimensionId()

proc destruct(self: Entity) {.impl: "entity_destruct".} =
  self.actionQueue = nil
  self.onewayPhysicsBlocks.setLen(0)
  self.description = nil
  self.riders.setLen(0)
  self.ridersToRemove.setLen(0)
  self.riderIDs.setLen(0)
  self.leashRopeSystem = nil

proc reload(self: Entity) {.impl: "entity_reload".} =
  if self.region != nil:
    self.description = self.definitionList.getDescription(false)
    if not self.initialized:
      var name = ""
      case int32(self.initMethod)
      of 4: name = "minecraft:entity_transformed"
      of 3: name = "minecraft:entity_born"
      of 2: name = "minecraft:entity_spawned"
      else: discard
      if name.len != 0:
        self.description[].executeEvent(self, name, self.initParams)
        self.description = self.definitionList.getDescription(true)
    if not self.level.isClientSide():
      self.initializeComponents(self.initMethod, self.initParams)
      self.reloadComponents(self.initMethod, self.initParams)
      self.definitionList.clearChangedDescription()
      self.reloadHardcoded(self.initMethod, self.initParams)
    else:
      self.reloadHardcodedClient(self.initMethod, self.initParams)
    self.initialized = true
    self.move(zeroVec3)
    self.initMethod = EntityInitializationMethod(5)
    self.initParams.parameters.clear()

proc isRegionValid(self: Entity): bool {.impl: "entity_isRegionValid".} =
  self.region != nil

proc updateDescription(self: Entity) {.impl: "entity_updateDescription".} =
  self.description = self.definitionList.getDescription(true)

proc getLevel(self: Entity): Level {.impl: "entity_getLevel".} =
  self.level

proc initializeComponents(self: Entity, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "entity_initializeComponents".} =
  if not self.initialized:
    self.posPrev = self.pos
    self.posOld = self.pos
    self.rotPrev = self.rot
    self.removed = false
    self.hurtColor = Color(r: 1.0, g: 0.0, b: 0.0, a: 0.6)
    self.unke4 = Color.`NIL`
  let changed = self.definitionList.getChangedDescription()
  if changed.ageable != nil:
    discard tryInitComponent(self.description.ageable != nil, self.ageableComponent,
      makeRef(AgeableComponent, self))
  if changed.tameable != nil:
    discard tryInitComponent(self.description.tameable != nil, self.tameableComponent,
      newTameableComponent(self))
  if changed.environmentSensor != nil:
    discard tryInitComponent(self.description.environmentSensor != nil, self.environmentSensorComponent,
      makeRef(EnvironmentSensorComponent, self))
  if changed.damageSensor != nil:
    discard tryInitComponent(self.description.damageSensor != nil, self.damageSensorComponent,
      makeRef(DamageSensorComponent, self))
  if changed.projectile != nil:
    discard tryInitComponent(self.description.projectile != nil, self.projectileComponent,
      newProjectileComponent(self))
  if changed.tameMount != nil:
    discard tryInitComponent(self.description.tameMount != nil, self.mountTamingComponent,
      makeRef(MountTamingComponent, self))
  if changed.timer != nil:
    discard tryInitComponent(self.description.timer != nil, self.timerComponent,
      makeRef(TimerComponent, self))
  if changed.scaleByAge != nil:
    discard tryInitComponent(self.description.scaleByAge != nil, self.scaleByAgeComponent,
      makeRef(ScaleByAgeComponent, self))
  if changed.transformation != nil:
    discard tryInitComponent(self.description.transformation != nil, self.transformationComponent,
      makeRef(TransformationComponent, self))
  if changed.railMovement != nil:
    discard tryInitComponent(self.description.railMovement != nil, self.railMovementComponent,
      makeRef(RailMovementComponent, self))
  if changed.targetNearbySensor != nil:
    discard tryInitComponent(self.description.targetNearbySensor != nil, self.targetNearbyComponent,
      makeRef(TargetNearbyComponent, self))
  if changed.rideable != nil:
    discard tryInitComponent(self.description.rideable != nil, self.rideableComponent,
      makeRef(RideableComponent, self))
  if changed.nameable != nil:
    discard tryInitComponent(self.description.nameable != nil, self.nameableComponent,
      newNameableComponent(self))
  if changed.shooter != nil:
    discard tryInitComponent(self.description.shooter != nil, self.shooterComponent,
      newShooterComponent(self))
  if changed.interact != nil:
    discard tryInitComponent(self.description.interact != nil, self.interactComponent,
      makeRef(InteractComponent, self))
  if changed.equippable != nil:
    discard tryInitComponent(self.description.equippable != nil, self.equippableComponent,
      newEquippableComponent(self))
  if changed.itemHopper != nil:
    discard tryInitComponent(self.description.itemHopper != nil, self.hopperComponent,
      makeRef(HopperComponent, self))
  if changed.railSensor != nil:
    discard tryInitComponent(self.description.railSensor != nil, self.railActivatorComponent,
      makeRef(RailActivatorComponent, self))
  if changed.peek != nil:
    discard tryInitComponent(self.description.peek != nil, self.peekComponent,
      makeRef(PeekComponent, self))
  if changed.agentCommand != nil:
    discard tryInitComponent(self.description.agentCommand != nil, self.agentCommandComponent,
      newAgentCommandComponent(self))
  if changed.addRider != nil:
    discard tryInitComponent(self.description.addRider != nil, self.addRiderComponent,
      makeRef(AddRiderComponent, self))
  if changed.tradeTable != nil:
    discard tryInitComponent(self.description.tradeTable != nil, self.tradeableComponent,
      newTradeableComponent(self))
  if changed.shareables != nil:
    discard tryInitComponent(self.description.shareables != nil, self.shareableComponent,
      makeRef(ShareableComponent, self))
  if changed.spawnEntity != nil:
    discard tryInitComponent(self.description.spawnEntity != nil, self.spawnEntityComponent,
      newSpawnEntityComponent(self))
  if int32(initMethod) != 1:
    if changed.variant != nil and self.description.variant != nil:
      self.entityData.setInt(2, self.description.variant.value)
    if changed.markVariant != nil and self.description.markVariant != nil:
      self.entityData.setInt(0x2c, self.description.markVariant.value)
    if changed.color != nil and self.description.color != nil:
      self.entityData.setByte(3, cast[int8](self.description.color.value))
  if changed.explode != nil:
    if self.description.explode == nil:
      self.explodeComponent = nil
      self.setFlag(10, false)
    else:
      discard tryInitComponent(true, self.explodeComponent, makeRef(ExplodeComponent, self))
  if changed.sittable != nil:
    if not tryInitComponent(self.description.sittable != nil, self.sitComponent, newSitComponent(self)):
      self.setFlag(23, false)
  if changed.inventory != nil:
    if self.description.inventory == nil:
      self.containerComponent = nil
      self.entityData.setByte(0x2d, 0)
      self.entityData.setInt(0x2e, 0)
      self.entityData.setInt(0x2f, 0)
    else:
      discard tryInitComponent(true, self.containerComponent, newContainerComponent(self))
  let d = self.description
  if d.groundOffset != nil:
    self.unk134 = d.groundOffset.value
  if d.pushThrough != nil:
    self.unk144 = d.pushThrough.value
  if d.soundVolume != nil:
    self.unk1e0 = d.soundVolume.value
  self.setFlag(15, d.nameable != nil and d.nameable.alwaysShow)
  self.setFlag(11, d.isBaby != nil)
  self.setFlag(35, d.isStackable != nil)
  self.setFlag(9, d.isCharged != nil)
  self.setFlag(8, d.isSaddled != nil)
  self.setFlag(34, d.isChested != nil)
  self.setFlag(10, d.isIgnited != nil)
  self.setFlag(38, d.isShaking != nil)
  self.setFlag(29, d.isSheared != nil)
  self.setFlag(27, d.isTamed != nil)
  if d.scale == nil:
    self.entityData.setFloat(0x27, 1.0'f32)
  else:
    self.entityData.setFloat(0x27, d.scale.value)
  if d.collisionBox != nil:
    self.setSize(d.collisionBox.width, d.collisionBox.height)
  self.setFlag(19, self.description.canClimb != nil)
  self.setFlag(21, self.description.canFly != nil)
  self.setFlag(43, self.description.inputGroundControlled != nil)
  self.setCanPowerJump(self.description.canPowerJump != nil)
  if self.description.strength != nil:
    self.entityData.setInt(0x4c, self.description.strength.max)
    var v = self.description.strength.value
    let limit = self.entityData.getInt(0x4c)
    if limit <= v:
      v = limit
    self.entityData.setInt(0x4b, v)
  let immune = self.description.fireImmune != nil
  self.fireImmune = immune
  self.unk174 = immune
  self.unk185 = self.description.hurtWhenWet != nil

proc setVariant(self: Entity, variant: int32) {.impl: "entity_setVariant".} =
  self.entityData.setInt(2, variant)

proc setMarkVariant(self: Entity, variant: int32) {.impl: "entity_setMarkVariant".} =
  self.entityData.setInt(0x2c, variant)

proc setColor(self: Entity, color: PaletteColor) {.impl: "entity_setColor".} =
  self.entityData.setByte(3, int8(color))

proc setStatusFlag(self: Entity, flag: EntityFlags, value: bool) {.impl: "entity_setStatusFlag".} =
  self.setFlag(int32(flag) and 0x3f, value)

proc updateBBFromDescription(self: Entity) {.impl: "entity_updateBBFromDescription".} =
  if self.description != nil and self.description.collisionBox != nil:
    let box = self.description.collisionBox
    self.setSize(box.width, box.height)

proc setCanClimb(self: Entity, value: bool) {.impl: "entity_setCanClimb".} =
  self.setFlag(19, value)

proc setCanFly(self: Entity, value: bool) {.impl: "entity_setCanFly".} =
  self.setFlag(21, value)

proc setWASDControlled(self: Entity, value: bool) {.impl: "entity_setWASDControlled".} =
  self.setFlag(43, value)

proc setStrengthMax(self: Entity, value: int32) {.impl: "entity_setStrengthMax".} =
  self.entityData.setInt(0x4c, value)

proc setStrength(self: Entity, value: int32) {.impl: "entity_setStrength".} =
  var v = value
  let m = self.entityData.getInt(0x4c)
  if m <= v:
    v = m
  self.entityData.setInt(0x4b, v)

proc reloadComponents(self: Entity, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "entity_reloadComponents".} =
  let changed = self.definitionList.getChangedDescription()
  if self.description.addRider != nil and changed.addRider != nil:
    self.addRiderComponent[].reloadComponent()
  if self.description.transformation != nil and changed.transformation != nil:
    self.transformationComponent[].reloadComponent()

proc addDefinitionGroup(self: Entity, name: string) {.impl: "entity_addDefinitionGroup".} =
  self.definitionList.addDefinition(name)

proc removeDefinitionGroup(self: Entity, name: string) {.impl: "entity_removeDefinitionGroup".} =
  self.definitionList.removeDefinition(name)

proc hasDefinitionGroup(self: Entity, name: string): bool {.impl: "entity_hasDefinitionGroup".} =
  self.definitionList.hasDefinition(name)

proc hasComponent(self: Entity, name: string): bool {.impl: "entity_hasComponent".} =
  self.description[].hasComponent(name)

proc hasInventory(self: Entity): bool {.impl: "entity_hasInventory".} =
  self.containerComponent != nil

proc getContainerComponent(self: Entity): ContainerComponent {.impl: "entity_getContainerComponent".} =
  self.containerComponent

proc getInventory(self: Entity): Container {.impl: "entity_getInventory".} =
  self.containerComponent.container

proc hasCategory(self: Entity, category: EntityCategory): bool {.impl: "entity_hasCategory".} =
  (self.categories and int32(category)) == int32(category)

proc hasType(self: Entity, entityType: EntityType): bool {.impl: "entity_hasType".} =
  (self.getEntityTypeId() and int32(entityType)) == int32(entityType)

proc hasFamily(self: Entity, family: string): bool {.impl: "entity_hasFamily".} =
  if self.description != nil and self.description.typeFamily != nil:
    return family in self.description.typeFamily.family
  false

proc isSpawnableInCreative(T: typedesc[Entity], entityType: EntityType): bool {.impl: "entity_isSpawnableInCreative".} =
  const spawnable = [0x130b'i32, 0x130c, 0x130d, 0x130a, 0x530e, 0x131c, 0x1310, 0x1312, 0xb21, 0xb26,
    0x40b27, 0x110b22, 0x110b30, 0x110b2e, 0xb25, 0x40b23, 0x40b28, 0x30b20, 0x30b2f, 0x10b24,
    0x30f, 0x2311, 0x5316, 0x8113, 0xb29, 0xb2a, 0xb2b, 0x205317, 0x133, 0x205318,
    0x205319, 0x215b1b, 0x215b1a, 0xb31, 0x40b37, 0xb68, 0xb39, 0xb69, 0xb2d, 0xb36]
  int32(entityType) in spawnable

proc hasUniqueID(self: Entity): bool {.impl: "entity_hasUniqueID".} =
  self.uniqueID.id != -1

proc hasRuntimeID(self: Entity): bool {.impl: "entity_hasRuntimeID".} =
  self.runtimeID.id != 0

proc getRuntimeID(self: Entity): EntityRuntimeID {.impl: "entity_getRuntimeID".} =
  self.runtimeID

proc getUniqueID(self: Entity): EntityUniqueID {.impl: "entity_getUniqueID".} =
  if self.uniqueID.id == -1:
    self.uniqueID = self.level.getNewUniqueID()
  self.uniqueID

proc setRuntimeID(self: Entity, id: EntityRuntimeID) {.impl: "entity_setRuntimeID".} =
  self.runtimeID = id

proc setUniqueID(self: Entity, id: EntityUniqueID) {.impl: "entity_setUniqueID".} =
  self.uniqueID = id

proc readAdditionalSaveData(self: Entity, tag: CompoundTag) {.impl: "entity_readAdditionalSaveData".} =
  tryLoadComponent(self.description.tradeTable != nil, self.tradeableComponent,
    newTradeableComponent(self), tag)
  if self.tradeableComponent != nil:
    self.tradeableComponent.readAdditionalSaveData(tag)
  self.limitedLife = tag.getInt("limitedLife")

proc addAdditionalSaveData(self: Entity, tag: CompoundTag) {.impl: "entity_addAdditionalSaveData".} =
  if self.tradeableComponent != nil:
    self.tradeableComponent.addAdditionalSaveData(tag)
  tag.putInt("limitedLife", self.limitedLife)

proc isInClouds(self: Entity): bool {.impl: "entity_isInClouds".} =
  self.pos.y < 132.0'f32 and not (128.0'f32 >= self.pos.y)

proc getVariant(self: Entity): int32 {.impl: "entity_getVariant".} =
  self.entityData.getInt(2)

proc getMarkVariant(self: Entity): int32 {.impl: "entity_getMarkVariant".} =
  self.entityData.getInt(0x2c)

proc getTarget(self: Entity): Entity {.impl: "entity_getTarget".} =
  if self.level != nil and self.targetID.id != -1:
    return self.level.fetchEntity(self.targetID, false)
  nil

proc getLevelConst(self: Entity): Level {.impl: "entity_getLevelConst".} =
  self.level

proc getTargetId(self: Entity): EntityUniqueID {.impl: "entity_getTargetId".} =
  self.targetID

proc setTarget(self: Entity, target: Entity) {.impl: "entity_setTarget".} =
  if target.isNil:
    if self.targetID.id != -1:
      if self.description.onTargetEscape != nil:
        var params: VariantParameterList
        self.initParams(params)
        discard self.description[].executeTrigger(self, self.description.onTargetEscape.trigger, params)
      self.targetID = invalidID
  else:
    let id = target.getUniqueID()
    if self.targetID.id != id.id:
      self.targetID = target.getUniqueID()
      if self.description.onTargetAcquired != nil:
        var params: VariantParameterList
        self.initParams(params)
        discard self.description[].executeTrigger(self, self.description.onTargetAcquired.trigger, params)
      if EntityClassTree.isMob(EntityType(self.getEntityTypeId())):
        let event = LevelSoundEvent(0x57 + (if self.flag(11): 1 else: 0))
        let p = self.getPos()
        let h = self.getHeadHeight()
        self.playSynchronizedSound(event, Vec3(x: p.x, y: (h - self.heightOffset) + p.y, z: p.z), -1, false)

proc initParams(self: Entity, params: var VariantParameterList) {.impl: "entity_initParams".} =
  params.paramSetEntity("self", self)
  if self.level != nil:
    if self.targetID.id != -1:
      let target = self.level.fetchEntity(self.targetID, false)
      if target != nil:
        params.paramSetEntity("target", target)

proc isBaby(self: Entity): bool {.impl: "entity_isBaby".} =
  self.flag(11)

proc getAttachPos(self: Entity, location: EntityLocation): Vec3 {.impl: "entity_getAttachPos".} =
  case int32(location)
  of 0:
    let p = self.getPos()
    Vec3(x: p.x, y: p.y - self.heightOffset, z: p.z)
  of 1, 2:
    self.aabb.getCenter()
  of 3:
    let p = self.getPos()
    let h = self.getHeadHeight()
    Vec3(x: p.x, y: (h - self.heightOffset) + p.y, z: p.z)
  of 4:
    let y = self.getHeadHeight() + -0.2'f32
    let a = self.rot.y * mthDegRad
    let c = 0.15'f32 * cos(a)
    let s = sin(a) * 0.15'f32
    let p = self.getPos()
    Vec3(x: p.x - s, y: y + p.y, z: c + p.z)
  else:
    self.getPos()

proc findAttackTarget(self: Entity): Entity {.impl: "entity_findAttackTarget".} =
  nil

proc setBlockTarget(self: Entity, pos: BlockPos) {.impl: "entity_setBlockTarget".} =
  self.entityData.setPosItem(0x30, pos)

proc getBlockTarget(self: Entity): BlockPos {.impl: "entity_getBlockTarget".} =
  self.entityData.getPos(0x30)

proc getStatusFlag(self: Entity, flag: EntityFlags): bool {.impl: "entity_getStatusFlag".} =
  self.flag(int32(flag) and 0x3f)

proc isStackable(self: Entity): bool {.impl: "entity_isStackable".} =
  self.flag(35)

proc getAge(self: Entity): int32 {.impl: "entity_getAge".} =
  if self.ageableComponent == nil: 0'i32 else: self.ageableComponent[].getAge()

proc isTame(self: Entity): bool {.impl: "entity_isTame".} =
  self.flag(27)

proc getOwner(self: Entity): Mob {.impl: "entity_getOwner".} =
  self.level.getMob(EntityUniqueID(id: self.entityData.getInt64(5)))

proc getOwnerId(self: Entity): EntityUniqueID {.impl: "entity_getOwnerId".} =
  EntityUniqueID(id: self.entityData.getInt64(5))

proc getPlayerOwner(self: Entity): Player {.impl: "entity_getPlayerOwner".} =
  self.level.getPlayer(EntityUniqueID(id: self.entityData.getInt64(5)))

proc setOwner(self: Entity, id: EntityUniqueID) {.impl: "entity_setOwner".} =
  self.entityData.setInt64(5, id.id)

proc isSitting(self: Entity): bool {.impl: "entity_isSitting".} =
  self.flag(23)

proc setSitting(self: Entity, value: bool) {.impl: "entity_setSitting".} =
  self.setFlag(23, value)

proc isInWall(self: Entity): bool {.impl: "entity_isInWall".} =
  self.region.isInWall(Vec3(x: self.pos.x, y: self.pos.y + self.getHeadHeight(), z: self.pos.z))

proc isInWater(self: Entity): bool {.impl: "entity_isInWater".} =
  self.inWater

proc isInWaterOrRain(self: Entity): bool {.impl: "entity_isInWaterOrRain".} =
  let weather = self.region.getDimension2().getWeather()
  let p = self.getPos()
  let top = Vec3(x: p.x, y: p.y + self.height, z: p.z)
  if self.inWater:
    true
  else:
    weather.isRainingAt(self.region, initBlockPos(top))

proc getRegion(self: Entity): BlockSource {.impl: "entity_getRegion".} =
  self.region

proc setPersistent(self: Entity) {.impl: "entity_setPersistent".} =
  self.persistent = true

proc isInLava(self: Entity): bool {.impl: "entity_isInLava".} =
  let x0 = self.aabb.min.x + 0.1'f32
  let y0 = self.aabb.min.y + 0.4'f32
  let z0 = 0.1'f32 + self.aabb.min.z
  let x1 = self.aabb.max.x + -0.1'f32
  let y1 = self.aabb.max.y + -0.4'f32
  let z1 = -0.1'f32 + self.aabb.max.z
  let box = initAABB(
    minss(x1, x0), minss(y1, y0), minss(z1, z0),
    maxss(x1, x0), maxss(y1, y0), maxss(z1, z0))
  self.region.containsMaterial(box, MaterialType(6))

proc isFree(self: Entity, offset: Vec3, grow: float32): bool {.impl: "entity_isFree".} =
  let box = self.aabb.grow(Vec3(x: grow, y: grow, z: grow)).cloneMove(offset)
  if self.region.fetchAABBs(box, true)[].len == 0:
    not self.region.containsAnyLiquid(box)
  else:
    false

proc isFree(self: Entity, offset: Vec3): bool {.impl: "entity_isFreeV2".} =
  let box = self.aabb.cloneMove(offset)
  if self.region.fetchAABBs(box, true)[].len == 0:
    not self.region.containsAnyLiquid(box)
  else:
    false

proc move(self: Entity, delta: Vec3) {.impl: "entity_move".} =
  var dx = delta.x
  var dy = delta.y
  var dz = delta.z
  if self.isImmobile() or 500.0'f32 < abs(dx) or 500.0'f32 < abs(dy) or 500.0'f32 < abs(dz):
    dx = 0
    dy = 0
    dz = 0
  if self.unkd4:
    self.moveBBs(Vec3(x: dx, y: dy, z: dz))
    self.pos.x = (self.aabb.max.x + self.aabb.min.x) * 0.5'f32
    self.pos.y = (self.heightOffset + self.aabb.min.y) - self.ySlideOffset
    self.pos.z = (self.aabb.max.z + self.aabb.min.z) * 0.5'f32
    return

  discard self.region.fetchCollisionShapes(self.region, self.aabb, addr self.unk134, false, self)
  if self.stuckInWeb:
    self.stuckInWeb = false
    dx = dx * 0.25'f32
    dy = dy * 0.05'f32
    dz = 0.25'f32 * dz
    self.velocity = zeroVec3
  var origX = dx
  let origY = dy
  var origZ = dz
  let oldBB = self.aabb
  var sneaking = false
  if self.onGround and self.isSneaking():
    sneaking = true
    let down = -(self.footSize * 1.01'f32)
    block edge:
      if zfNe(dx, 0.0'f32):
        var cur = dx
        while true:
          let box = self.aabb.cloneMove(Vec3(x: cur, y: down, z: 0))
          if self.region.fetchCollisionShapes(self.region, box, nil, false, self)[].len != 0:
            break
          if 0.05'f32 > dx and -0.05'f32 <= dx:
            dx = 0
            origX = 0
            break
          cur = dx + (if dx > 0.0'f32: -0.05'f32 else: 0.05'f32)
          dx = cur
          origX = cur
          if zfEq(cur, 0.0'f32):
            break
      if zfNe(dz, 0.0'f32):
        while true:
          let box = self.aabb.cloneMove(Vec3(x: 0, y: down, z: dz))
          if self.region.fetchCollisionShapes(self.region, box, nil, false, self)[].len != 0:
            break
          if not (dz >= 0.05'f32) and -0.05'f32 <= dz:
            dz = 0
            origZ = 0
            break edge
          origZ = dz + (if dz > 0.0'f32: -0.05'f32 else: 0.05'f32)
          dz = origZ
          if zfEq(origZ, 0.0'f32):
            break
      if zfNe(dx, 0.0'f32) and zfNe(dz, 0.0'f32):
        var cur = dx
        while true:
          let box = self.aabb.cloneMove(Vec3(x: cur, y: down, z: dz))
          if self.region.fetchCollisionShapes(self.region, box, nil, false, self)[].len != 0:
            break edge
          if not (0.05'f32 > dx) or not (dx >= -0.05'f32):
            cur = dx + (if dx > 0.0'f32: -0.05'f32 else: 0.05'f32)
            dx = cur
          else:
            dx = 0
            cur = 0
          origX = cur
          if 0.05'f32 > dz and -0.05'f32 <= dz:
            dz = 0
            break
          origZ = dz + (if dz > 0.0'f32: -0.05'f32 else: 0.05'f32)
          dz = origZ
          if zfEq(cur, 0.0'f32) or zfEq(origZ, 0.0'f32):
            break
        origZ = dz
  let moveVec = Vec3(x: dx, y: dy, z: dz)
  let sweep = self.aabb.expanded(moveVec)
  let shapes = self.region.fetchCollisionShapes(self.region, sweep, addr self.unk134, false, self)
  let mobNear = self.collidableMobNear
  if self.flag(35):
    self.testForEntityStacking(self.region, sweep, shapes[])
  elif self.collidableMobNear:
    self.testForCollidableMobs(self.region, sweep, shapes[])
    self.collidableMobNear = false
  var oneWay = true
  if self.onewayPhysicsBlocks.len == 0 and not self.unk1d9:
    oneWay = self.unkcd4
  var vy = Vec3(x: 0, y: dy, z: 0)
  var vx = Vec3(x: dx, y: 0, z: 0)
  var vz = Vec3(x: 0, y: 0, z: dz)
  var penY = 0.0'f32
  var penX = 0.0'f32
  var penZ = 0.0'f32
  var pen = 0.0'f32
  for i in 0 ..< shapes[].len:
    vy = shapes[][i].clipCollide(self.aabb, vy, oneWay, addr pen)
    penY = if not (penY >= pen): pen else: penY
  self.moveBBs(vy)
  for i in 0 ..< shapes[].len:
    vx = shapes[][i].clipCollide(self.aabb, vx, oneWay, addr pen)
    penX = if not (penX >= pen): pen else: penX
  self.moveBBs(vx)
  for i in 0 ..< shapes[].len:
    vz = shapes[][i].clipCollide(self.aabb, vz, oneWay, addr pen)
    penZ = if not (penZ >= pen): pen else: penZ
  self.moveBBs(vz)
  let penSum = penX + penY + penZ
  if not self.unkcd4 or 1.1920928955078125e-07'f32 < penSum:
    if not self.unkcd4 and 1.1920928955078125e-07'f32 < penSum and
        1.1920928955078125e-07'f32 < self.unkcd8:
      self.unkcd4 = true
  else:
    self.unkcd4 = false
  self.unkcd8 = penSum
  let movedX = vx.x + vy.x + vz.x
  let movedY = vx.y + vy.y + vz.y
  let movedZ = vx.z + vy.z + vz.z
  dx = movedX
  dy = movedY
  dz = movedZ
  let step = self.footSize
  if not (step <= 0.0'f32 or (not self.onGround and (0.0'f32 <= origY or zfEq(origY, movedY))) or
      (zfEq(origX, movedX) and zfEq(origZ, movedZ))):
    var stepX = Vec3(x: origX, y: 0, z: 0)
    var stepY = Vec3(x: 0, y: step, z: 0)
    var stepZ = Vec3(x: 0, y: 0, z: origZ)
    let movedBB = self.aabb
    let movedSubs = self.subBBs
    self.aabb.set(oldBB)
    let again = self.region.fetchCollisionShapes(self.region, self.aabb.expanded(moveVec), nil, true, self)
    if again != shapes:
      shapes[] = again[]
    if mobNear:
      self.testForCollidableMobs(self.region, sweep, shapes[])
    for i in 0 ..< shapes[].len:
      stepY = shapes[][i].clipCollide(self.aabb, stepY, oneWay, nil)
    self.moveBBs(stepY)
    for i in 0 ..< shapes[].len:
      stepX = shapes[][i].clipCollide(self.aabb, stepX, oneWay, nil)
    self.moveBBs(stepX)
    for i in 0 ..< shapes[].len:
      stepZ = shapes[][i].clipCollide(self.aabb, stepZ, oneWay, nil)
    self.moveBBs(stepZ)
    var back = Vec3(x: -stepY.x, y: -stepY.y, z: -stepY.z)
    for i in 0 ..< shapes[].len:
      back = shapes[][i].clipCollide(self.aabb, back, oneWay, nil)
    self.moveBBs(back)
    stepY.x = stepY.x + back.x
    stepY.y = stepY.y + back.y
    stepY.z = stepY.z + back.z
    dz = stepY.z + stepX.z + stepZ.z
    dy = stepY.y + stepX.y + stepZ.y
    dx = stepY.x + stepX.x + stepZ.x
    if self.region.fetchCollisionShapes(self.region, self.aabb, nil, true, self)[].len != 0 or
        dz * dz + dx * dx <= movedZ * movedZ + movedX * movedX:
      dx = movedX
      dy = movedY
      dz = movedZ
      self.aabb.set(movedBB)
      for i in 0 ..< self.subBBs.len:
        self.subBBs[i] = movedSubs[i]
    else:
      var slide = true
      if self.level.isClientSide():
        let lpId = self.level.getPrimaryLocalPlayer().getUniqueID()
        slide = self.getUniqueID().id == lpId.id
      if slide:
        self.ySlideOffset = self.ySlideOffset + stepY.y
  self.pos.x = (self.aabb.max.x + self.aabb.min.x) * 0.5'f32
  self.pos.y = (self.heightOffset + self.aabb.min.y) - self.ySlideOffset
  self.pos.z = (self.aabb.max.z + self.aabb.min.z) * 0.5'f32
  self.unkd8 = zfNe(origZ, dz) or zfNe(origX, dx)
  self.unkd9 = zfNe(origY, dy)
  var ground = true
  if 0.0'f32 <= origY or zfEq(origY, dy):
    ground = zfEq(origY, 0.0'f32) and self.onGround and zfEq(origY, dy)
  self.onGround = ground
  self.unkda = zfNe(origZ, dz) or zfNe(origY, dy) or zfNe(origX, dx)
  self.checkFallDamage(dy, ground)
  if zfNe(origX, dx):
    self.velocity.x = 0
    self.onBlockCollision(0)
  if zfNe(origY, dy):
    let bp = self.getBlockOnPos()
    let blk = self.region.getBlock(bp)
    blk.updateEntityAfterFallOn(self)
    self.onBlockCollision(1)
    if not blk.isType(Block.mAir) and self.onGround:
      blk.onStepOn(self, bp)
    if not sneaking:
      let wx = self.pos.x - self.posOld.x
      let wz = self.pos.z - self.posOld.z
      self.walkDist = sqrt(wz * wz + wx * wx) * 0.6'f32 + self.walkDist
  if zfNe(origZ, dz):
    self.velocity.z = 0
    self.onBlockCollision(2)
  self.playMovementSound(self.unkd9)
  self.ySlideOffset = self.ySlideOffset * 0.4'f32

proc moveBBs(self: Entity, delta: Vec3) {.impl: "entity_moveBBs".} =
  self.aabb.move(delta)
  for i in 0 ..< self.subBBs.len:
    self.subBBs[i].move(delta)

proc testForEntityStacking(self: Entity, region: BlockSource, box: AABB, boxes: var seq[AABB]) {.impl: "entity_testForEntityStacking".} =
  for e in region.getEntities(self, box.grow(Vec3(x: 0.25, y: 0.25, z: 0.25)))[]:
    if e.flag(35) and e.aabb.intersects(box):
      boxes.add e.aabb

proc testForCollidableMobs(self: Entity, region: BlockSource, box: AABB, boxes: var seq[AABB]) {.impl: "entity_testForCollidableMobs".} =
  for e in region.getEntities(self, box.grow(Vec3(x: 0.25, y: 0.25, z: 0.25)))[]:
    if e.collidableMob and e.aabb.intersects(box):
      boxes.add e.aabb

proc getBlockOnPos(self: Entity): BlockPos {.impl: "entity_getBlockOnPos".} =
  let x0 = floorI(self.aabb.min.x)
  let x1 = floorI(self.aabb.max.x + 1.0'f32) +% 1
  let z0 = floorI(self.aabb.min.z)
  let z1 = floorI(1.0'f32 + self.aabb.max.z) +% 1
  let top = floorI(-0.2'f32 + self.aabb.min.y)
  let low = floorI(self.aabb.min.y + -1.2'f32)

  if x0 != x1 and z0 != z1:
    for level in 0'i32 ..< 4'i32:
      var x = x0
      while true:
        var z = z0
        while true:
          if self.region.getBlockID(x, top -% level, z).value != BlockID.AIR.value:
            return BlockPos(x: x, y: top -% level, z: z)
          z = z +% 1
          if z == z1:
            break
        x = x +% 1
        if x == x1:
          break
    for level in 0'i32 ..< 4'i32:
      var x = x0
      while true:
        var z = z0
        while true:
          let id = self.region.getBlockID(x, low -% level, z)
          if id.value == Block.mFence.blockId.value or id.hasProperty(BlockProperty(0x10)) or
              id.value == Block.mCobblestoneWall.blockId.value:
            return BlockPos(x: x, y: low -% level, z: z)
          z = z +% 1
          if z == z1:
            break
        x = x +% 1
        if x == x1:
          break
  initBlockPos(self.pos)

proc playMovementSound(self: Entity, onGround: bool) {.impl: "entity_playMovementSound".} =
  let dx = self.pos.x - self.posOld.x
  let dy = self.pos.y - self.posOld.y
  let dz = self.pos.z - self.posOld.z
  if self.isSilent():
    return
  let ladder = Block.mLadder.blockId
  var dist: float32
  if self.region.getBlockID(floorI(self.pos.x), floorI(self.aabb.min.y), floorI(self.pos.z)).value == ladder.value and
      (self.flag(19) or self.flag(18)):
    dist = dz * dz + dx * dx + dy * dy
  else:
    dist = dz * dz + dx * dx
  dist = sqrt(dist) * 0.3'f32 + self.unk150
  self.unk150 = dist
  if not (dist > float32(self.unk154)):
    return
  self.unk154 = ftoi(dist) + 1
  let ix = floorI(self.pos.x)
  let iy = floorI(self.aabb.min.y)
  let iz = floorI(self.pos.z)
  if self.region.getBlockID(ix, iy, iz).value == ladder.value and (self.flag(19) or self.flag(18)):
    var p = self.getPos()
    p.y = p.y - self.heightOffset
    if not self.isSilent():
      self.level.playSound(self.region, LevelSoundEvent(2), p, int32(ladder.value),
        EntityType(self.getEntityTypeId()), self.flag(11), false)
  elif not self.isInWater():
    if onGround and not self.isSneaking():
      let id = self.region.getBlockID(self.getBlockOnPos())
      if id.value != BlockID.AIR.value:
        self.playStepSound(initBlockPos(self.pos), int32(id.value))
  else:
    let center = self.aabb.getCenter()
    if not self.isSilent():
      var v = float32(sqrt(float64((dz * dz + dx * dx) * 0.2'f32 + dy * dy)) * 0.3499999940395355)
      v = minss(v, 1.0'f32)
      self.level.playSound(self.region, LevelSoundEvent(0x1c), center, ftoi(v * 2147483648.0'f32),
        EntityType(self.getEntityTypeId()), self.flag(11), false)

proc onLadder(self: Entity, includeVines: bool): bool {.impl: "entity_onLadder".} =
  let id = self.region.getBlockID(floorI(self.pos.x), floorI(self.aabb.min.y), floorI(self.pos.z))
  result = id.value == Block.mLadder.blockId.value
  if not result and includeVines:
    result = id.value == Block.mVine.blockId.value

proc canClimb(self: Entity): bool {.impl: "entity_canClimb".} =
  self.flag(19)

proc isClimbing(self: Entity): bool {.impl: "entity_isClimbing".} =
  self.flag(18)

proc playSound(self: Entity, event: LevelSoundEvent, pos: Vec3, data: int32) {.impl: "entity_playSound".} =
  if not self.isSilent():
    self.level.playSound(self.region, event, pos, data, EntityType(self.getEntityTypeId()), self.flag(11), false)

proc onOnewayCollision(self: Entity, pos: BlockPos) {.impl: "entity_onOnewayCollision".} =
  var box = initAABB(Vec3.ZERO, Vec3.ONE)
  box.move(initVec3(pos))
  if box notin self.onewayPhysicsBlocks:
    self.onewayPhysicsBlocks.add box

proc onOnewayCollision(self: Entity, box: AABB) {.impl: "entity_onOnewayCollisionV2".} =
  if box notin self.onewayPhysicsBlocks:
    self.onewayPhysicsBlocks.add box

proc updateOnewayCollisions(self: Entity, region: BlockSource) {.impl: "entity_updateOnewayCollisions".} =
  var i = 0
  while i < self.onewayPhysicsBlocks.len:
    if not self.onewayPhysicsBlocks[i].intersects(self.aabb):
      self.onewayPhysicsBlocks.delete(i)
    else:
      inc i

proc canDestroyBlock(self: Entity, blk: Block): bool {.impl: "entity_canDestroyBlock".} =
  true

proc checkEntityOnewayCollision(T: typedesc[Entity], region: BlockSource, pos: BlockPos) {.impl: "entity_checkEntityOnewayCollision".} =
  var box = initAABB(zeroVec3, Vec3(x: 1, y: 1, z: 1))
  box.move(initVec3(pos))
  for e in region.getEntities(nil, box)[]:
    e.onOnewayCollision(pos)

proc getCollidableMob(self: Entity): bool {.impl: "entity_getCollidableMob".} =
  self.collidableMob

proc makeStuckInWeb(self: Entity) {.impl: "entity_makeStuckInWeb".} =
  self.stuckInWeb = true
  self.fallDistance = 0

proc isUnderLiquid(self: Entity, material: MaterialType): bool {.impl: "entity_isUnderLiquid".} =
  let head = Vec3(x: self.pos.x, y: self.getHeadHeight() + self.pos.y, z: self.pos.z)
  if not self.ride.isNil:
    if self.ride.aabb.contains(head):
      return false
  let y = self.pos.y + self.getHeadHeight()
  let ix = floorI(self.pos.x)
  let iy = floorI(float32(floorI(y)))
  let iz = floorI(self.pos.z)
  let mat = self.region.getMaterial(ix, iy, iz)
  if not mat.isLiquid():
    false
  elif not mat.isType(material):
    false
  else:
    let h = LiquidBlock.getHeightFromData(int32(self.region.getData(ix, iy, iz)))
    not (y >= (float32(iy + 1) + 0.1111111119389534'f32) - h)

proc isRiding(self: Entity): bool {.impl: "entity_isRiding".} =
  not self.ride.isNil

proc updateOwnerChunk(self: Entity) {.impl: "entity_updateOwnerChunk".} =
  let cp = initChunkPos(initBlockPos(self.pos))
  if self.added and self.region != nil and not self.removed and
      (self.chunkPos.x != cp.x or self.chunkPos.z != cp.z) and (self.categories and 1) == 0:
    let old = self.region.getChunk(self.chunkPos)
    let chunk = self.region.getChunk(cp)
    if old != nil and chunk != nil:
      chunk.addEntity(old.removeEntity(self))

proc isInWorld(self: Entity): bool {.impl: "entity_isInWorld".} =
  self.added and self.region != nil and not self.removed

proc setPos(self: Entity, pos: EntityPos) {.impl: "entity_setPos".} =
  if pos.hasPos:
    self.setPos(pos)
  else:
    self.setPos(self.pos)
  if pos.hasRot:
    self.setRot(pos.rot)
  else:
    self.setRot(self.rot)

proc setPos(self: Entity, pos: Vec3) {.impl: "entity_setPosV2".} =
  self.pos = pos
  let half = self.width * 0.5'f32
  let y = (pos.y - self.heightOffset) + self.ySlideOffset
  self.aabb.set(pos.x - half, y, pos.z - half, pos.x + half, self.height + y, half + pos.z)
  if self.added and not self.level.isClientSide():
    self.updateOwnerChunk()

proc getPos(self: Entity): Vec3 {.impl: "entity_getPos".} =
  self.pos

proc getPosOld(self: Entity): Vec3 {.impl: "entity_getPosOld".} =
  self.posOld

proc getPosExtrapolated(self: Entity, alpha: float32): Vec3 {.impl: "entity_getPosExtrapolated".} =
  let a = self.getPosOld()
  let b = self.getPos()
  let c = self.getPosOld()
  Vec3(x: (b.x - c.x) * alpha + a.x, y: (b.y - c.y) * alpha + a.y, z: (b.z - c.z) * alpha + a.z)

proc getVelocity(self: Entity): Vec3 {.impl: "entity_getVelocity".} =
  self.velocity

proc setPreviousPosRot(self: Entity, pos: Vec3, rot: Vec2) {.impl: "entity_setPreviousPosRot".} =
  if not self.unk1db:
    self.posOld = pos
    self.posPrev = pos
    self.rotPrev = rot
    self.unk1db = true

proc getRadius(self: Entity): float32 {.impl: "entity_getRadius".} =
  (if self.width > self.height: self.width else: self.height) * 0.5'f32

proc isSkyLit(self: Entity, alpha: float32): bool {.impl: "entity_isSkyLit".} =
  let y = (self.pos.y - self.heightOffset) + (self.aabb.max.y - self.aabb.min.y) * -0.66'f32
  self.region.canSeeSky(initBlockPos(Vec3(x: self.pos.x, y: y, z: self.pos.z)))

proc getCenter(self: Entity, alpha: float32): Vec3 {.impl: "entity_getCenter".} =
  result.x = (self.pos.x - self.posPrev.x) * alpha + self.posPrev.x
  result.z = (self.pos.z - self.posPrev.z) * alpha + self.posPrev.z
  let bounds = self.aabb.getBounds()
  result.y = (bounds.y * 0.66'f32 - self.heightOffset) + self.posPrev.y +
    (self.pos.y - self.posPrev.y) * alpha

proc getInterpolatedPosition(self: Entity, alpha: float32): Vec3 {.impl: "entity_getInterpolatedPosition".} =
  Vec3(x: (self.pos.x - self.posPrev.x) * alpha + self.posPrev.x,
       y: (self.pos.y - self.posPrev.y) * alpha + self.posPrev.y,
       z: (self.pos.z - self.posPrev.z) * alpha + self.posPrev.z)

proc getBrightness(self: Entity, alpha: float32): float32 {.impl: "entity_getBrightness".} =
  var v: Vec3
  v.x = (self.pos.x - self.posPrev.x) * alpha + self.posPrev.x
  v.z = (self.pos.z - self.posPrev.z) * alpha + self.posPrev.z
  let bounds = self.aabb.getBounds()
  v.y = (((self.pos.y - self.posPrev.y) * alpha + self.posPrev.y) - self.heightOffset) +
    bounds.y * 0.66'f32
  self.region.getBrightness(initBlockPos(v))

proc getViewVector(self: Entity, alpha: float32): Vec3 {.impl: "entity_getViewVector".} =
  let rot = self.getInterpolatedRotation(alpha)
  let yaw = (-(rot.y * mthDegRad) - mthPi) * mthSinScale
  let pitch = mthSinScale * mthDegRad * rot.x
  let c = -mthSinIdx(ftoi(16384.0'f32 - pitch))
  result.y = mthSinIdx(ftoi(-pitch))
  let zc = mthSinIdx(ftoi(yaw + 16384.0'f32))
  result.x = mthSinIdx(ftoi(yaw)) * c
  result.z = c * zc

proc getInterpolatedRotation(self: Entity, alpha: float32): Vec2 {.impl: "entity_getInterpolatedRotation".} =
  result.x = (self.rot.x - self.rotPrev.x) * alpha + self.rotPrev.x
  result.y = (self.rot.y - self.rotPrev.y) * alpha + self.rotPrev.y
  if not self.ride.isNil and self.ride.inheritRotationWhenRiding:
    let r = self.ride.getInterpolatedRotation(alpha)
    result.x = result.x + r.x
    result.y = result.y + r.y

proc getViewVector2(self: Entity, alpha: float32): Vec2 {.impl: "entity_getViewVector2".} =
  let rot = self.getInterpolatedRotation(alpha)
  let f = (mthPi * -0.5'f32 + mthDegRad * rot.y) * mthSinScale
  result.y = -mthSinIdx(ftoi(f))
  result.x = -mthSinIdx(ftoi(f + 16384.0'f32))

proc equals(self: Entity, other: Entity): bool {.impl: "entity_equals".} =
  other.uniqueID == self.uniqueID

proc remove(self: Entity) {.impl: "entity_remove".} =
  if self.bossComponent != nil:
    for uuid in self.level.getPlayerList().keys:
      let player = self.level.getPlayer(uuid)
      if not player.isNil:
        self.bossComponent[].unRegisterPlayer(player)
  self.removed = true

proc setSize(self: Entity, width: float32, height: float32) {.impl: "entity_setSize".} =
  let scale = self.entityData.getFloat(0x27)
  var w = scale * width
  var h = scale * height
  w = maxss(w, 0.004999999888241291'f32)
  h = maxss(h, 0.004999999888241291'f32)
  if zfNe(w, self.width) or zfNe(h, self.height):
    self.width = w
    self.height = h
    let half = w * 0.5'f32
    let p = self.getPos()
    self.aabb.set(p.x - half, self.aabb.min.y, p.z - half, p.x + half,
      self.height + self.aabb.min.y, half + p.z)
    self.entityData.setFloat(0x36, width)
    self.entityData.setFloat(0x37, height)

proc setRot(self: Entity, rot: Vec2) {.impl: "entity_setRot".} =
  var y = rot.y
  self.rot.y = y
  var x = rot.x
  self.rot.x = x
  if 360.0'f32 < y:
    var prev = self.rotPrev.y
    while true:
      y = y + -360.0'f32
      prev = prev + -360.0'f32
      if not (360.0'f32 < y): break
    self.rot.y = y
    self.rotPrev.y = prev
  if not (y >= -360.0'f32):
    var prev = self.rotPrev.y
    while true:
      y = y + 360.0'f32
      prev = prev + 360.0'f32
      if y >= -360.0'f32: break
    self.rot.y = y
    self.rotPrev.y = prev
  if 360.0'f32 < x:
    var prev = self.rotPrev.x
    while true:
      x = x + -360.0'f32
      prev = prev + -360.0'f32
      if not (360.0'f32 < x): break
    self.rot.x = x
    self.rotPrev.x = prev
  if not (x >= -360.0'f32):
    var prev = self.rotPrev.x
    while true:
      x = x + 360.0'f32
      prev = prev + 360.0'f32
      if x >= -360.0'f32: break
    self.rot.x = x
    self.rotPrev.x = prev

proc turn(self: Entity, delta: Vec2, slow: bool) {.impl: "entity_turn".} =
  let oldX = self.rot.x
  let f = if slow: 0.15'f32 else: 1.0'f32
  let dy = delta.y
  self.rot.y = self.rot.y + dy * f
  let x = minss(maxss(oldX - f * delta.x, -90.0'f32), 90.0'f32)
  self.rot.x = x
  self.rotPrev.x = (self.rotPrev.x - oldX) + x
  self.rotPrev.y = dy * f + self.rotPrev.y

proc setEnforceRiderRotationLimit(self: Entity, value: bool) {.impl: "entity_setEnforceRiderRotationLimit".} =
  self.enforceRiderRotLimit = value

proc setInheritRotationWhenRiding(self: Entity, value: bool) {.impl: "entity_setInheritRotationWhenRiding".} =
  self.inheritRotationWhenRiding = value

proc getSpeedInMetersPerSecond(self: Entity): float32 {.impl: "entity_getSpeedInMetersPerSecond".} =
  let dz = self.pos.z - self.posOld.z
  let dx = self.pos.x - self.posOld.x
  let dy = self.pos.y - self.posOld.y
  sqrt(dz * dz + dx * dx + dy * dy) * 20.0'f32

proc enforceRiderRotationLimit(self: Entity): bool {.impl: "entity_enforceRiderRotationLimit".} =
  self.enforceRiderRotLimit

proc getAddPacket(self: Entity): Packet {.impl: "entity_getAddPacket".} =
  if self.getEntityTypeId() == 1:
    nil
  else:
    newAddEntityPacket(self)

proc interpolateTurn(self: Entity, delta: Vec2) {.impl: "entity_interpolateTurn".} =
  self.rot.y = delta.x * 0.15'f32 + self.rot.y
  self.rot.x = minss(maxss(self.rot.x - 0.15'f32 * delta.y, -90.0'f32), 90.0'f32)

proc normalTick(self: Entity) {.impl: "entity_normalTick".} =
  self.unk9c = self.pos
  if not self.level.isClientSide():
    self.setFlag(0, self.onFire >= 1)
  if self.isOnFire():
    if 0.2'f32 <= nextFloat(self.level.getRandom()):
      if not (nextFloat(self.level.getRandom()) >= 0.5'f32):
        let rnd = addr self.level.getRandom()
        let b = self.aabb
        let fx = nextFloat(rnd[])
        let fy = nextFloat(rnd[])
        let fz = nextFloat(rnd[])
        var p: Vec3
        p.x = (b.max.x - b.min.x) * fx + b.min.x
        let y = (b.max.y - b.min.y) * fy + b.min.y
        p.z = (b.max.z - b.min.z) * fz + b.min.z
        p.y = (if self.pos.y <= y: 0.0'f32 else: 1.0'f32) + y
        let particle = self.level.addParticle(ParticleType(4), p, zeroVec3, 0xfa)
        if particle != nil:
          particle.lifetime = particle.lifetime div 2
    else:
      let rnd = addr self.level.getRandom()
      let b = self.aabb
      let fx = nextFloat(rnd[])
      discard rnd[].genrand_int32()
      let fz = nextFloat(rnd[])
      let p = Vec3(x: (b.max.x - b.min.x) * fx + b.min.x, y: b.min.y,
                   z: (b.max.z - b.min.z) * fz + b.min.z)
      let particle = self.level.addParticle(ParticleType(0x10), p, zeroVec3, 0)
      if particle != nil:
        particle.setEmittingEntity(self)
  self.spawnTrailBubbles()
  self.baseTick()
  if self.railMovementComponent != nil: self.railMovementComponent[].tick()
  if self.ageableComponent != nil: self.ageableComponent[].tick()
  if self.breedableComponent != nil: self.breedableComponent.tick()
  if self.environmentSensorComponent != nil: self.environmentSensorComponent[].tick()
  if self.explodeComponent != nil: self.explodeComponent[].tick()
  if self.bossComponent != nil: self.bossComponent[].tick()
  if self.angryComponent != nil: self.angryComponent[].tick()
  if self.breathableComponent != nil: self.breathableComponent.tick()
  if self.projectileComponent != nil: self.projectileComponent.tick()
  if self.lookAtComponent != nil: self.lookAtComponent[].tick()
  if self.teleportComponent != nil: self.teleportComponent[].tick()
  if self.mountTamingComponent != nil: self.mountTamingComponent[].tick()
  if self.timerComponent != nil: self.timerComponent[].tick()
  if self.peekComponent != nil: self.peekComponent[].tick()
  if self.boostableComponent != nil: self.boostableComponent[].tick()
  if self.interactComponent != nil: self.interactComponent[].tick()
  if self.scaleByAgeComponent != nil: self.scaleByAgeComponent[].tick()
  if self.transformationComponent != nil: self.transformationComponent[].tick()
  if self.targetNearbyComponent != nil: self.targetNearbyComponent[].tick()
  if self.leashableComponent != nil: self.leashableComponent.tick()
  if self.hopperComponent != nil: self.hopperComponent[].tick()
  if self.commandBlockComponent != nil: self.commandBlockComponent.tick()
  if self.railActivatorComponent != nil: self.railActivatorComponent[].tick()
  if self.agentCommandComponent != nil: self.agentCommandComponent.tick()
  if self.spawnEntityComponent != nil: self.spawnEntityComponent.tick()

proc getRandomPointInAABB(self: Entity, random: var Random): Vec3 {.impl: "entity_getRandomPointInAABB".} =
  let b = self.aabb
  let fx = nextFloat(random)
  let fy = nextFloat(random)
  let fz = nextFloat(random)
  Vec3(x: (b.max.x - b.min.x) * fx + b.min.x,
       y: (b.max.y - b.min.y) * fy + b.min.y,
       z: (b.max.z - b.min.z) * fz + b.min.z)

proc baseTick(self: Entity) {.impl: "entity_baseTick".} =
  self.tickCount = self.tickCount + 1
  self.walkDistOld = self.walkDist
  if not self.unk1db:
    self.posOld = self.pos
    self.posPrev = self.pos
    self.rotPrev = self.rot
    self.unk1db = true
  self.unk1db = false
  self.teleported = false
  self.unkd0 = self.unkcc
  if not self.ride.isNil:
    self.ride.positionRider(self, 0'f32)
  let fade = self.unkcc
  if not (fade >= 1.0'f32):
    let v = self.velocity.xz()
    var len = sqrt(v.z * v.z + v.x * v.x + v.y * v.y)
    len = maxss(len, 0.2'f32)
    let sum = len + fade
    self.unkcc = if sum > 1.0'f32: 1.0'f32 else: sum
  self.updateInsideBlock()
  discard self.updateWaterState()
  let burning = self.flag(0)
  if not self.unk164:
    if burning != self.unk184:
      self.unk184 = burning
      self.unk180 = self.tickCount
  else:
    self.unk184 = burning
    if burning:
      self.unk180 = 0
  block fire:
    template rules: untyped = self.level.getGameRules()
    if self.fireImmune:
      break fire
    if rules.hasRule(ruleDestructive) and not rules.getBool(ruleDestructive):
      break fire
    let wet = self.isInWaterOrRain()
    if self.region.containsFireBlock(self.aabb):
      self.burn(1, true)
      if not wet:
        self.setOnFire(8)
        break fire
    elif not wet:
      break fire
    if not self.isOnFire():
      break fire
    if self.isInLava():
      break fire
    let center = self.aabb.getCenter()
    if not self.isSilent():
      self.level.playSound(self.region, LevelSoundEvent(0x1a), center, -1,
        EntityType(self.getEntityTypeId()), self.flag(11), false)
    self.onFire = 0
    for i in 0 ..< 5:
      let rnd = addr self.level.getRandom()
      let b = self.aabb
      let fx = nextFloat(rnd[])
      let fy = nextFloat(rnd[])
      let fz = nextFloat(rnd[])
      let p = Vec3(x: (b.max.x - b.min.x) * fx + b.min.x,
                   y: (b.max.y - b.min.y) * fy + b.min.y,
                   z: (b.max.z - b.min.z) * fz + b.min.z)
      discard self.level.addParticle(ParticleType(6), p, zeroVec3, 0)
  if self.level.isClientSide():
    self.onFire = if self.flag(0): 1 else: 0
  elif 0 < self.onFire:
    template rules: untyped = self.level.getGameRules()
    var t = self.onFire
    if self.fireImmune or (rules.hasRule(ruleDestructive) and not rules.getBool(ruleDestructive)):
      t = t - 4
      if t < 0:
        t = 0
    else:
      if t mod 20 == 0:
        discard self.doFireHurt(1)
        t = self.onFire
      t = t - 1
    self.onFire = t
  if self.isInLava():
    self.lavaHurt()
    self.fallDistance = self.fallDistance * 0.5'f32
  if self.pos.y < 0.0'f32:
    if not self.level.isClientSide():
      self.fallDistance = 0
      self.outOfWorld()
  if not self.level.isClientSide():
    self.setFlag(0, self.onFire >= 1)
  self.unk164 = false
  if self.changed:
    self.region.fireEntityChanged(self)
    self.changed = false

proc isFireImmune(self: Entity): bool {.impl: "entity_isFireImmune".} =
  template rules: untyped = self.level.getGameRules()
  if self.fireImmune:
    true
  elif not rules.hasRule(ruleDestructive):
    false
  else:
    not rules.getBool(ruleDestructive)

proc burn(self: Entity, damage: int32, fromEntity: bool) {.impl: "entity_burn".} =
  template rules: untyped = self.level.getGameRules()
  if not self.fireImmune:
    if rules.hasRule(ruleDestructive) and not rules.getBool(ruleDestructive):
      return
    let source = newEntityDamageSource(EntityDamageCause(7))
    if fromEntity:
      source.cause = EntityDamageCause(6)
    if not self.isInvulnerableTo(source):
      discard self.hurtImpl(source, damage, true, false)

proc rideTick(self: Entity) {.impl: "entity_rideTick".} =
  if self.ride.removed:
    self.stopRiding(true, false)
    return
  self.velocity = zeroVec3
  self.normalTick()
  if self.ride.isNil:
    return
  var id = self.ride.getControllingPlayer()
  var skip = false
  if self.level.getPrimaryLocalPlayer().isNil:
    skip = id.id != -1
  else:
    id = self.ride.getControllingPlayer()
    let localId = self.level.getPrimaryLocalPlayer().getUniqueID()
    skip = id.id != -1 and id.id == localId.id
  if not skip and (self.categories and 1) == 0:
    self.ride.positionRider(self, 0'f32)
  let ride = self.ride
  var y = (ride.rot.y - ride.rotPrev.y) + self.unk88.y
  self.unk88.y = y
  var x = (ride.rot.x - ride.rotPrev.x) + self.unk88.x
  self.unk88.x = x
  while 180.0'f32 <= y:
    y = y + -360.0'f32
  while not (y >= -180.0'f32):
    y = y + 360.0'f32
  while 180.0'f32 <= x:
    x = x + -360.0'f32
  while not (x >= -180.0'f32):
    x = x + 360.0'f32
  var dy = y * 0.5'f32
  dy = minss(dy, 10.0'f32)
  dy = maxss(dy, -10.0'f32)
  var dx = 0.5'f32 * x
  dx = minss(dx, 10.0'f32)
  dx = maxss(dx, -10.0'f32)
  self.unk88.y = y - dy
  self.unk88.x = x - dx

proc tick(self: Entity, region: BlockSource): bool {.impl: "entity_tick".} =
  if not region.hasChunksAt(initBlockPos(self.aabb.min), initBlockPos(self.aabb.max)) and not self.global:
    return false
  let counts = addr region.getLevel().tickCounts
  case int32(EntityClassTree.getMobCategory(EntityType(self.getEntityTypeId())))
  of 0x13f: inc counts.players
  of 0xb00: inc counts.monsters
  of 0x1300, 0x2300, 0x8100: inc counts.animals
  of 0x30f: inc counts.villagers
  else: inc counts.other
  if (self.categories and 1) == 0:
    self.region = region
    self.dimensionId = region.getDimensionId()
  if self.definitionList.hasChanged():
    self.description = self.definitionList.getDescription(true)
    self.reload()
  let life = self.entityData.getInt(0x4e)
  if self.hasLimitedLife != (0 < life):
    self.hasLimitedLife = 0 < life
    self.limitedLife = life
  if self.hasLimitedLife:
    let left = self.limitedLife
    self.limitedLife = left - 1
    if left < 2:
      self.remove()
      return false
  if self.added and not self.level.isClientSide():
    self.updateOwnerChunk()
  if self.ride.isNil or not self.ride.isControlledByLocalInstance():
    self.posOld = self.pos
    self.posPrev = self.pos
    self.rotPrev = self.rot
  self.manageRiders(region)
  if self.ride.isNil:
    self.normalTick()
  else:
    self.rideTick()
  var i = 0
  while i < self.onewayPhysicsBlocks.len:
    if not self.onewayPhysicsBlocks[i].intersects(self.aabb):
      self.onewayPhysicsBlocks.delete(i)
    else:
      inc i
  self.checkBlockCollisions()
  true

proc isGlobal(self: Entity): bool {.impl: "entity_isGlobal".} =
  self.global

proc isControlledByLocalInstance(self: Entity): bool {.impl: "entity_isControlledByLocalInstance".} =
  let player = self.level.getPlayer(self.getControllingPlayer())
  if player.isNil:
    not self.level.isClientSide()
  else:
    player.isLocalPlayer()

proc manageRiders(self: Entity, region: BlockSource) {.impl: "entity_manageRiders".} =
  while self.ridersToRemove.len != 0:
    self.removeRider(self.ridersToRemove.pop(), false)
  if not self.level.isClientSide():
    if self.rideableComponent == nil:
      self.removeAllRiders(false, false)
    else:
      let seats = cast[uint32](self.description.rideable.seatCount)
      let n = uint32(self.riders.len)
      if seats < n:
        var i = 0
        while true:

          let idx = self.riders.len + i - 1
          if idx < 0 or idx >= self.riders.len:
            break
          let r = self.riders[idx]
          if not r.isNil:
            self.removeRider(r, false)
          dec i
          if int(seats) - int(n) == i:
            break
    if self.unk1d1:
      for link in self.getLinks():
        self.sendLinkPacket(link)
    self.unk1d1 = false
    let n = self.riders.len
    for i in 0 ..< n:
      if i >= self.riders.len:
        break
      let r = self.riders[i]
      if (r.categories and 1) == 0 and not r.removed:
        discard r.tick(region)
        if self.unk1d1:
          return
  else:
    let n = self.riders.len
    for i in 0 ..< n:
      if i >= self.riders.len:
        break
      self.positionRider(self.riders[i], 0'f32)

proc getLinks(self: Entity): seq[EntityLink] {.impl: "entity_getLinks".} =
  for i in 0 ..< self.riderIDs.len:
    let kind = if i != 0: 2'u8 else: 1'u8
    let a = self.getUniqueID()
    result.add EntityLink(kind: kind, a: a, b: self.riderIDs[i], immediate: false)

proc sendLinkPacket(self: Entity, link: EntityLink) {.impl: "entity_sendLinkPacket".} =
  if not self.level.isClientSide():
    self.level.getPacketSender().send(SetEntityLinkPacket(unk4: 2, unk8: 1, link: link))

proc removeAllRiders(self: Entity, exitFromRider: bool, switchingRides: bool) {.impl: "entity_removeAllRiders".} =
  while self.ridersToRemove.len != 0:
    self.removeRider(self.ridersToRemove.pop(), false)
  let copy = self.riders
  for r in copy:
    r.stopRiding(false, exitFromRider)
  if switchingRides:
    self.animateHurt()

proc isRemoved(self: Entity): bool {.impl: "entity_isRemoved".} =
  self.removed

proc positionRider(self: Entity, rider: Entity, alpha: float32) {.impl: "entity_positionRider".} =
  for r in self.ridersToRemove:
    if same(r, rider):
      return
  if self.rideableComponent != nil:
    self.rideableComponent[].positionRider(rider)
    return
  if self.level.isClientSide():
    if not rider.unk1db:
      rider.posOld = rider.pos
      rider.posPrev = rider.pos
      rider.rotPrev = rider.rot
      rider.unk1db = true
    let lock = rider.entityData.getInt8(0x3a)
    var limit = rider.entityData.getFloat(0x3b)
    let rotOff = rider.entityData.getFloat(0x3c)
    let seat = rider.entityData.getVec3(0x39)
    let a = self.rot.y * mthDegRad
    let c = cos(a)
    let s = sin(-a)
    let x = seat.z * s + seat.x * c
    let z = seat.z * c - seat.x * s
    rider.setPos(Vec3(x: x + self.unk9c.x, y: seat.y + self.unk9c.y, z: z + self.unk9c.z))
    if (rider.categories and 2) != 0:
      rider.enforceRiderRotLimit = lock != 0
      if lock == 0:
        Mob(rider).setRiderLockedBodyRot(0'f32)
        limit = 181.0
      else:
        let yaw = self.rot.y
        Mob(rider).yBodyRot = rotOff + yaw
        Mob(rider).setRiderLockedBodyRot(rotOff + yaw)
      Mob(rider).setRiderRotLimit(limit)

proc getRideableComponent(self: Entity): ref RideableComponent {.impl: "entity_getRideableComponent".} =
  self.rideableComponent

proc getEntityData(self: Entity): var SynchedEntityData {.impl: "entity_getEntityData".} =
  self.entityData

proc getRide(self: Entity): Entity {.impl: "entity_getRide".} =
  self.ride

proc tryPlaceAt(self: Entity, pos: Vec3): bool {.impl: "entity_tryPlaceAt".} =
  let old = self.pos
  self.setPos(pos)
  var hit = false
  for box in self.region.fetchAABBs(self.aabb, true)[]:
    if box.intersects(self.aabb):
      hit = true
  if hit:
    self.setPos(old)
    return false
  true

proc exitRide(self: Entity, ride: Entity, exitDist: float32) {.impl: "entity_exitRide".} =
  let rp = ride.pos
  if not (0.0'f32 >= exitDist):
    let rot = self.getInterpolatedRotation(0'f32)
    let yaw = (-(rot.y * mthDegRad) - mthPi) * mthSinScale
    let c = -mthSinIdx(ftoi(16384.0'f32 - mthSinScale * mthDegRad * rot.x))
    var vx = mthSinIdx(ftoi(yaw)) * c
    var vz = c * mthSinIdx(ftoi(yaw + 16384.0'f32))
    var vy = self.getHeadHeight() + 1.0'f32
    let len = sqrt(vy * vy + vx * vx + vz * vz)
    if 9.999999747378752e-05'f32 <= len:
      let inv = 1.0'f32 / len
      vx = vx * inv
      vy = vy * inv
      vz = vz * inv
    else:
      vx = 0
      vy = 0
      vz = 0

    var target = Vec3(x: vx * 1.600000023841858'f32 + rp.x, y: vy * 1.600000023841858'f32 + rp.y,
                      z: vz * 1.600000023841858'f32 + rp.z)
    self.setRot(self.getRotation())
    for attempt in 0 ..< 3:
      if attempt != 0:
        target.y = target.y + 1.0'f32
      let old = self.pos
      self.setPos(target)
      var hit = false
      for box in self.region.fetchAABBs(self.aabb, true)[]:
        if box.intersects(self.aabb):
          hit = true
      if not hit:
        return
      self.setPos(old)
  let h = self.getHeadHeight()
  self.setRot(self.getRotation())
  self.setPos(Vec3(x: rp.x, y: rp.y + h + self.heightOffset, z: rp.z))

proc getRotation(self: Entity): Vec2 {.impl: "entity_getRotation".} =
  result = self.rot
  if not self.ride.isNil and self.ride.inheritRotationWhenRiding:
    let r = self.ride.getRotation()
    result.x = result.x + r.x
    result.y = result.y + r.y

proc moveTo(self: Entity, pos: Vec3, rot: Vec2) {.impl: "entity_moveTo".} =
  self.setRot(rot)
  self.setPos(Vec3(x: pos.x, y: pos.y + self.heightOffset, z: pos.z))

proc getRidingHeight(self: Entity): float32 {.impl: "entity_getRidingHeight".} =
  self.heightOffset

proc addRider(self: Entity, rider: Entity) {.impl: "entity_addRider".} =
  block place:
    if (rider.categories and 1) != 0:
      if self.riders.len != 0 and (self.riders[0].categories and 1) == 0:
        self.riders.insert(unowned(rider), 0)
        self.riderIDs.insert(rider.getUniqueID(), 0)
        break place
    self.riders.add unowned(rider)
    self.riderIDs.add rider.getUniqueID()
  let n = self.riders.len
  for i in 0 ..< n:
    if i >= self.riders.len:
      break
    self.positionRider(self.riders[i], 0'f32)
  self.unk1d1 = true

proc findRider(self: Entity, rider: Entity): int32 {.impl: "entity_findRider".} =
  for i, r in self.riders:
    if same(r, rider):
      return int32(i)
  int32(self.riders.len)

proc findRiderID(self: Entity, rider: Entity): int32 {.impl: "entity_findRiderID".} =
  let id = rider.getUniqueID()
  for i, r in self.riderIDs:
    if r.id == id.id:
      return int32(i)
  int32(self.riderIDs.len)

proc flagRiderToRemove(self: Entity, rider: Entity) {.impl: "entity_flagRiderToRemove".} =
  self.ridersToRemove.add unowned(rider)

proc removeRider(self: Entity, rider: Entity, exitFromRider: bool) {.impl: "entity_removeRider".} =
  for i in 0 ..< self.riders.len:
    if same(self.riders[i], rider):
      self.riders.delete(i)
      break
  let id = rider.getUniqueID()

  var at = self.riderIDs.len - 1
  for i in 0 ..< self.riderIDs.len:
    if self.riderIDs[i].id == id.id:
      at = i
      break
  if at >= 0:
    self.riderIDs.delete(at)
  self.unk1d1 = true
  let a = self.getUniqueID()
  let b = rider.getUniqueID()
  if not self.level.isClientSide():
    self.level.getPacketSender().send(SetEntityLinkPacket(unk4: 2, unk8: 1,
        link: EntityLink(kind: 0, a: a, b: b, immediate: exitFromRider)))
  if self.boostableComponent != nil and (rider.categories and 1) != 0:
    self.boostableComponent[].removeRider(Player(rider))

proc getBoostableComponent(self: Entity): ref BoostableComponent {.impl: "entity_getBoostableComponent".} =
  self.boostableComponent

proc startRiding(self: Entity, ride: Entity): bool {.impl: "entity_startRiding".} =
  if not ride.canAddRider(self):
    return false
  if self.isSneaking():
    return false
  self.unk88 = zeroVec2
  if not self.ride.isNil:
    self.stopRiding(true, false)
  self.ride = ride
  ride.addRider(self)
  self.checkBlockCollisions()
  true

proc stopRiding(self: Entity, exitFromRider: bool, switchingRides: bool) {.impl: "entity_stopRiding".} =
  if self.ride.isNil:
    self.rideID = invalidID
  else:
    if exitFromRider:
      self.exitRide(self.ride, 1.6'f32)
    if switchingRides:
      self.ride.removeRider(self, true)
      self.rideID = invalidID
    else:
      self.ride.flagRiderToRemove(self)
      self.rideID = self.ride.getUniqueID()
    if not self.removed:
      if self.level.isClientSide() and (self.categories and 1) != 0:
        if Player(self).isLocalPlayer():
          self.level.getPacketSender().send(InteractPacket(unk4: 2, unk8: 1, action: 3, targetId: self.ride.runtimeID))
  self.ride = nil

proc setSeatDescription(self: Entity, pos: Vec3, seat: SeatDescription) {.impl: "entity_setSeatDescription".} =
  let cur = self.entityData.getVec3(0x39)
  let dz = cur.z - pos.z
  let dx = cur.x - pos.x
  let dy = cur.y - pos.y
  if 1.4210854715202004e-14'f32 < dz * dz + dx * dx + dy * dy:
    self.entityData.setVec3(0x39, pos)
  self.entityData.setByte(0x3a, int8(seat.lockRiderRotation))
  self.entityData.setFloat(0x3b, seat.lockRiderRotationDegrees)
  self.entityData.setFloat(0x3c, seat.rotateRiderBy)

proc buildDebugInfo(self: Entity, text: var string) {.impl: "entity_buildDebugInfo".} =
  discard

proc buildDebugGroupInfo(self: Entity, text: var string) {.impl: "entity_buildDebugGroupInfo".} =
  text.add self.definitionList.definitionListToString()

proc outOfWorld(self: Entity) {.impl: "entity_outOfWorld".} =
  self.remove()

proc checkFallDamage(self: Entity, dy: float32, onGround: bool) {.impl: "entity_checkFallDamage".} =
  if not self.isInWater():
    discard self.updateWaterState()
  if onGround:
    if self.fallDistance <= 0.0'f32:
      return
    let bp = self.getBlockOnPos()
    let blk = self.region.getBlock(bp)
    blk.onFallOn(self.region, bp, self, self.fallDistance)
    if not self.level.isClientSide():
      blk.transformOnFall(self.region, bp, self, self.fallDistance)
    if (self.categories and 2) != 0 and not blk.isType(Block.mAir) and not (3.0'f32 >= self.fallDistance):
      if self.level.isClientSide():
        self.spawnDustParticles()
        self.fallDistance = 0
        return
      self.level.broadcastEntityEvent(self, EntityEvent(0x26), 0)
  elif not (dy >= 0.0'f32):
    self.fallDistance = self.fallDistance - dy
    return
  self.fallDistance = 0

proc spawnDustParticles(self: Entity) {.impl: "entity_spawnDustParticles".} =
  let f = self.fallDistance + -3.0'f32
  let i = ftoi(f)
  if not Entity.dustParticleCountInit:

    var v = float32((if zfNe(float32(i), f): 1'i32 else: 0'i32) + i) * 0.06666667014360428'f32 + 0.2'f32
    v = minss(v, 2.5'f32)
    Entity.dustParticleCount = uint32(ftoi64(float64(v) * 150.0))
    Entity.dustParticleCountInit = true
  let bp = self.getBlockOnPos()
  let fb = self.region.getBlockAndData(bp)
  if fb.id.value != 0:
    let p = Vec3(x: self.pos.x, y: float32(bp.y) + 1.0'f32, z: self.pos.z)
    var n = 0'u32
    while n < Entity.dustParticleCount:
      let rx = nextFloat(self.level.getRandom())
      let ry = nextFloat(self.level.getRandom())
      let rz = nextFloat(self.level.getRandom())
      let dir = Vec3(x: rx * 0.2'f32 + -0.1'f32, y: ry * 0.1'f32, z: rz * 0.2'f32 + -0.1'f32)
      discard self.level.addTerrainParticle(p, dir, int32(fb.id.value) or (int32(fb.data) shl 8), bp)
      inc n

proc causeFallDamage(self: Entity, distance: float32) {.impl: "entity_causeFallDamage".} =
  for rider in self.riders:
    rider.causeFallDamage(distance)

proc handleFallDistanceOnServer(self: Entity, distance: float32, inWater: bool) {.impl: "entity_handleFallDistanceOnServer".} =
  discard

proc getHeadHeight(self: Entity): float32 {.impl: "entity_getHeadHeight".} =
  0

proc getCameraOffset(self: Entity): float32 {.impl: "entity_getCameraOffset".} =
  0

proc moveRelative(self: Entity, strafe: float32, forward: float32, friction: float32) {.impl: "entity_moveRelative".} =
  var d = sqrt(forward * forward + strafe * strafe)
  if 0.009999999776482582'f32 <= d:
    d = maxss(d, 1.0'f32)
    let s = strafe * (friction / d)
    let f = (friction / d) * forward
    let a = mthDegRad * self.rot.y
    let sn = sin(a)
    let cs = cos(a)
    self.velocity.x = (cs * s - sn * f) + self.velocity.x
    self.velocity.z = s * sn + f * cs + self.velocity.z

proc hasTeleported(self: Entity): bool {.impl: "entity_hasTeleported".} =
  self.teleported

proc teleportTo(self: Entity, pos: Vec3, a2: int32, a3: int32) {.impl: "entity_teleportTo".} =
  if not self.ride.isNil:
    self.stopRiding(true, true)
  self.fallDistance = 0
  self.posPrev = pos
  self.posOld = pos
  self.velocity = zeroVec3
  self.setRot(self.rot)
  self.setPos(Vec3(x: pos.x, y: pos.y + self.heightOffset, z: pos.z))
  self.teleported = true

proc tryTeleportTo(self: Entity, pos: Vec3, landOnBlock: bool, avoidLiquid: bool, a4: int32, a5: int32): bool {.impl: "entity_tryTeleportTo".} =
  var bp = initBlockPos(pos)
  if not self.region.hasChunksAt(bp, 1):
    return false
  var found = not landOnBlock
  if 0 < bp.y and landOnBlock:
    found = false
    while true:
      let id = self.region.getBlockID(BlockPos(x: bp.x, y: bp.y - 1, z: bp.z))
      if not Block.mSolid[id.value]:
        bp.y = bp.y - 1
      else:
        found = true
      if not (0 < bp.y and not found):
        break
  if not found:
    return false
  let half = self.width * 0.5'f32
  var box = self.aabb
  let p = Vec3(x: pos.x, y: float32(bp.y), z: pos.z)
  box.set(p.x - half, p.y + self.ySlideOffset, p.z - half, p.x + half,
    self.height + (p.y + self.ySlideOffset), half + p.z)
  if self.region.fetchAABBs(box, true)[].len != 0 or
      (avoidLiquid and self.region.containsAnyLiquid(box)):
    false
  else:
    self.teleportTo(p, a4, a5)
    true

proc distanceTo(self: Entity, other: Entity): float32 {.impl: "entity_distanceTo".} =
  let dz = self.pos.z - other.pos.z
  let dx = self.pos.x - other.pos.x
  let dy = self.pos.y - other.pos.y
  sqrt(dz * dz + dx * dx + dy * dy)

proc distanceTo(self: Entity, pos: Vec3): float32 {.impl: "entity_distanceToV2".} =
  let dz = self.pos.z - pos.z
  let dx = self.pos.x - pos.x
  let dy = self.pos.y - pos.y
  sqrt(dz * dz + dx * dx + dy * dy)

proc distanceToSqr(self: Entity, pos: Vec3): float32 {.impl: "entity_distanceToSqr".} =
  let dz = self.pos.z - pos.z
  let dx = self.pos.x - pos.x
  let dy = self.pos.y - pos.y
  dz * dz + dx * dx + dy * dy

proc distanceToSqr(self: Entity, other: Entity): float32 {.impl: "entity_distanceToSqrV2".} =
  let dz = self.pos.z - other.pos.z
  let dx = self.pos.x - other.pos.x
  let dy = self.pos.y - other.pos.y
  dz * dz + dx * dx + dy * dy

proc distanceSqrToBlockPosCenter(self: Entity, pos: BlockPos): float32 {.impl: "entity_distanceSqrToBlockPosCenter".} =
  let dx = (0.5'f32 - self.pos.x) + float32(pos.x)
  let dy = (0.5'f32 - self.pos.y) + float32(pos.y)
  let dz = (0.5'f32 - self.pos.z) + float32(pos.z)
  dz * dz + dx * dx + dy * dy

proc playerTouch(self: Entity, player: Player) {.impl: "entity_playerTouch".} =
  discard

proc push(self: Entity, other: Entity, pushSelfOnly: bool) {.impl: "entity_push".} =
  let myRide = self.level.fetchEntity(self.rideID, false)
  let otherRide = other.level.fetchEntity(other.rideID, false)
  if self.ride.isNil and other.ride.isNil and not same(myRide, other) and not same(otherRide, self):
    var dx = other.pos.x - self.pos.x
    var dz = other.pos.z - self.pos.z
    let ax = if dx < 0.0'f32: self.pos.x - other.pos.x else: dx
    let az = if dz < 0.0'f32: self.pos.z - other.pos.z else: dz
    let m = maxss(az, ax)
    if 0.009999999776482582'f32 <= m:
      let s = 1.0'f32 / sqrt(m)
      let t = minss(1.0'f32, s)
      let f = s * 0.05'f32 * t * (1.0'f32 - self.unk144)
      dx = dx * f
      dz = f * dz
      self.push(Vec3(x: -dx, y: 0, z: -dz))
      if not pushSelfOnly:
        other.push(Vec3(x: dx, y: 0, z: dz))

proc push(self: Entity, delta: Vec3) {.impl: "entity_pushV2".} =
  self.velocity.x = self.velocity.x + delta.x
  self.velocity.y = self.velocity.y + delta.y
  self.velocity.z = self.velocity.z + delta.z

proc partialPush(self: Entity, delta: Vec3) {.impl: "entity_partialPush".} =
  self.push(delta)

proc markHurt(self: Entity) {.impl: "entity_markHurt".} =
  self.hurtMarked = true

proc hurt(self: Entity, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "entity_hurt".} =
  if self.isInvulnerableTo(source):
    false
  else:
    self.hurtImpl(source, damage, knock, ignite)

proc hurtImpl(self: Entity, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "entity_hurtImpl".} =
  self.markHurt()
  if self.description != nil and self.description.onHurt != nil:
    var params: VariantParameterList
    self.initParams(params)
    discard self.description[].executeTrigger(self, self.description.onHurt.trigger, params)
  if self.projectileComponent != nil:
    self.projectileComponent.hurt(source)
  false

proc getProjectileComponent(self: Entity): ProjectileComponent {.impl: "entity_getProjectileComponent".} =
  self.projectileComponent

proc isInvulnerableTo(self: Entity, source: EntityDamageSource): bool {.impl: "entity_isInvulnerableTo".} =
  var attacker: Entity = nil
  if source.isEntitySource():
    if (source.getEntity().categories and 1) != 0:
      attacker = source.getEntity()
  if not self.invulnerable:
    false
  elif int32(source.getCause()) == 12:
    false
  elif not attacker.isNil:
    not attacker.isCreative()
  else:
    true

proc doFireHurt(self: Entity, damage: int32): bool {.impl: "entity_doFireHurt".} =
  if self.description != nil and self.description.onIgnite != nil:
    var params: VariantParameterList
    self.initParams(params)
    discard self.description[].executeTrigger(self, self.description.onIgnite.trigger, params)
  let source = newEntityDamageSource(EntityDamageCause(7))
  if not self.isInvulnerableTo(source):
    self.hurtImpl(source, damage, true, false)
  else:
    false

proc onLightningHit(self: Entity) {.impl: "entity_onLightningHit".} =
  self.burn(5, true)
  if self.onFire == 0:
    self.setOnFire(8)

proc spawnTamingParticles(self: Entity, success: bool) {.impl: "entity_spawnTamingParticles".} =
  let kind = ParticleType(if success: 0x11 else: 4)
  for i in 0 ..< 7:
    self.gaussianParticle(kind)

proc randomHeartPos(self: Entity): Vec3 {.impl: "entity_randomHeartPos".} =
  let px = self.pos.x
  let fx = nextFloat(self.random)
  let w = self.width
  let y = self.pos.y + 0.5'f32
  let fy = nextFloat(self.random)
  let pz = self.pos.z
  let h = self.height
  let fz = nextFloat(self.random)
  let w2 = self.width
  Vec3(x: (px - w) + (fx + fx) * w, y: fy * h + y, z: (pz - w2) + (fz + fz) * w2)

proc onTame(self: Entity) {.impl: "entity_onTame".} =
  discard

proc onFailedTame(self: Entity) {.impl: "entity_onFailedTame".} =
  discard

proc isInLove(self: Entity): bool {.impl: "entity_isInLove".} =
  self.flag(7)

proc canMate(self: Entity, partner: Entity): bool {.impl: "entity_canMate".} =
  if self.breedableComponent == nil: false else: self.breedableComponent.canMate(partner)

proc onMate(self: Entity, partner: Mob) {.impl: "entity_onMate".} =
  discard

proc isAngry(self: Entity): bool {.impl: "entity_isAngry".} =
  self.flag(24)

proc isSheared(self: Entity): bool {.impl: "entity_isSheared".} =
  self.flag(29)

proc isChested(self: Entity): bool {.impl: "entity_isChested".} =
  self.flag(34)

proc isIgnited(self: Entity): bool {.impl: "entity_isIgnited".} =
  self.flag(10)

proc hasSaddle(self: Entity): bool {.impl: "entity_hasSaddle".} =
  self.flag(8)

proc isCharged(self: Entity): bool {.impl: "entity_isCharged".} =
  self.flag(26)

proc setCharged(self: Entity, value: bool) {.impl: "entity_setCharged".} =
  self.setFlag(26, value)

proc isPowered(self: Entity): bool {.impl: "entity_isPowered".} =
  self.flag(9)

proc setPowered(self: Entity, value: bool) {.impl: "entity_setPowered".} =
  self.setFlag(9, value)

proc setTempted(self: Entity, value: bool) {.impl: "entity_setTempted".} =
  self.setFlag(6, value)

proc getTempted(self: Entity): bool {.impl: "entity_getTempted".} =
  self.flag(6)

proc setSaddle(self: Entity, value: bool) {.impl: "entity_setSaddle".} =
  self.setFlag(8, value)

proc setClimbing(self: Entity, value: bool) {.impl: "entity_setClimbing".} =
  self.setFlag(18, value)

proc isSwimmer(self: Entity): bool {.impl: "entity_isSwimmer".} =
  self.flag(20)

proc setSwimmer(self: Entity, value: bool) {.impl: "entity_setSwimmer".} =
  self.setFlag(20, value)

proc canFly(self: Entity): bool {.impl: "entity_canFly".} =
  self.flag(21)

proc isMoving(self: Entity): bool {.impl: "entity_isMoving".} =
  self.flag(32)

proc setMoving(self: Entity, value: bool) {.impl: "entity_setMoving".} =
  self.setFlag(32, value)

proc isResting(self: Entity): bool {.impl: "entity_isResting".} =
  self.flag(22)

proc setResting(self: Entity, value: bool) {.impl: "entity_setResting".} =
  self.setFlag(22, value)

proc isStanding(self: Entity): bool {.impl: "entity_isStanding".} =
  self.flag(37)

proc setStanding(self: Entity, value: bool) {.impl: "entity_setStanding".} =
  self.setFlag(37, value)

proc isWASDControlled(self: Entity): bool {.impl: "entity_isWASDControlled".} =
  self.flag(43)

proc canPowerJump(self: Entity): bool {.impl: "entity_canPowerJump".} =
  self.flag(44)

proc setCanPowerJump(self: Entity, value: bool) {.impl: "entity_setCanPowerJump".} =
  self.setFlag(44, value)

proc getJumpDuration(self: Entity): int32 {.impl: "entity_getJumpDuration".} =
  int32(self.entityData.getInt8(10))

proc setJumpDuration(self: Entity, duration: int32) {.impl: "entity_setJumpDuration".} =
  self.entityData.setByte(10, cast[int8](uint8(duration and 0xff)))

proc getControllingSeat(self: Entity): int32 {.impl: "entity_getControllingSeat".} =
  int32(self.entityData.getInt8(0x4a))

proc setControllingSeat(self: Entity, seat: int32) {.impl: "entity_setControllingSeat".} =
  self.entityData.setByte(0x4a, cast[int8](uint8(seat and 0xff)))

proc getInventorySize(self: Entity): int32 {.impl: "entity_getInventorySize".} =
  let equip = self.getEquipSlots()
  self.getChestSlots() + equip

proc getEquipSlots(self: Entity): int32 {.impl: "entity_getEquipSlots".} =
  if self.equippableComponent == nil: 0'i32 else: self.equippableComponent.getSlotCount()

proc getChestSlots(self: Entity): int32 {.impl: "entity_getChestSlots".} =
  if self.flag(34) and self.containerComponent != nil:
    if self.entityData.getInt(0x4b) < 1:
      return self.entityData.getInt(0x2e)
    let perStrength = self.entityData.getInt(0x2f)
    return self.entityData.getInt(0x4b) *% perStrength
  0

proc getStrength(self: Entity): int32 {.impl: "entity_getStrength".} =
  self.entityData.getInt(0x4b)

proc handleEntityEvent(self: Entity, event: EntityEvent, data: int32) {.impl: "entity_handleEntityEvent".} =
  let ev = int32(event)
  if ev < 0x39:
    if ev == 6 or ev == 7:
      self.spawnTamingParticles(ev == 7)
    elif ev == 0x15:
      for i in 0 ..< 3:
        self.gaussianParticle(ParticleType(0x11))
    elif ev == 0x26:
      self.spawnDustParticles()
  else:
    case ev
    of 0x39:
      self.spawnEatParticles(initItemInstance(data, 1, 0), 5)
    of 0x3c:
      for i in 0 ..< 7:
        self.gaussianParticle(ParticleType(0x21))
    of 0x3d:
      self.spawnDeathParticles()
      let p = self.getPos()
      let h = self.getHeadHeight()
      let at = Vec3(x: p.x, y: (h - self.heightOffset) + p.y, z: p.z)
      if not self.isSilent():
        self.level.playSound(self.region, LevelSoundEvent(0xd), at, -1,
          EntityType(self.getEntityTypeId()), self.flag(11), false)
    of 0x3e:
      if self.tradeableComponent != nil:
        self.tradeableComponent.notifyTrade(data)
    of 0x3f:
      if data == 0 or self.leashRopeSystem == nil:
        self.leashRopeSystem = nil
      else:
        self.leashRopeSystem.cutAtPercent(0.5'f32)
      self.setLeashHolder(invalidID)
    else:
      discard
  if self.tradeableComponent != nil:
    self.tradeableComponent.handleEntityEvent(event, data)

proc spawnDeathParticles(self: Entity) {.impl: "entity_spawnDeathParticles".} =
  for i in 0 ..< 20:
    let r1 = nextFloat(self.random)
    let r2 = nextFloat(self.random)
    let r3 = nextFloat(self.random)
    let px = self.pos.x
    let fx = nextFloat(self.random)
    let py = self.pos.y
    let w = self.width
    let fy = nextFloat(self.random)
    let pz = self.pos.z
    let h = self.height
    let off = self.heightOffset
    let fz = nextFloat(self.random)
    let dir = Vec3(x: r1 * 0.019999999552965164'f32, y: r2 * 0.019999999552965164'f32,
                   z: r3 * 0.019999999552965164'f32)
    let p = Vec3(x: (px - w) + (fx + fx) * w, y: (py - off) + fy * h,
                 z: (pz - self.width) + (fz + fz) * self.width)
    discard self.level.addParticle(ParticleType(5), p, dir, 0)

proc spawnEatParticles(self: Entity, item: ItemInstance, count: int32) {.impl: "entity_spawnEatParticles".} =
  var event: int32
  if int32(item.getUseAnimation()) == 2:
    event = 0x1d
  else:
    var left = count
    while 0 < left:
      let pitch = self.rot.x * mthDegRad
      let yaw = self.rot.y * mthDegRad
      let a = (nextFloat(self.random) + -0.5'f32) * 0.1'f32
      let b = Math.random() * 0.1'f32 + 0.1'f32
      let cp = cos(pitch)
      let sp = sin(-pitch)
      let bs = sp * b
      let cy = cos(yaw)
      let sy = sin(-yaw)
      let c = (nextFloat(self.random) + -0.5'f32) * 0.3'f32
      let e = -nextFloat(self.random) * 0.6'f32 + -0.30000001192092896'f32
      let oy = sp * 0.6'f32 + e * cp
      let t = cp * 0.6'f32 - e * sp
      let ox = t * sy + c * cy
      let oz = t * cy - c * sy
      let px = self.pos.x
      let py = self.pos.y
      let hh = self.getHeadHeight()
      let p = Vec3(x: px + ox, y: py + hh + oy, z: oz + self.pos.z)
      let dir = Vec3(x: a * cy - bs * sy, y: b * cp + 0.05'f32, z: -bs * cy - a * sy)
      discard self.level.addParticle(ParticleType(0x2c), p, dir, item.getIdAux())
      dec left
    event = 0x1e
  let pos = self.getPos()
  let h = self.getHeadHeight()
  let at = Vec3(x: pos.x, y: (h - self.heightOffset) + pos.y, z: pos.z)
  if self.isSilent():
    return
  self.level.playSound(self.region, LevelSoundEvent(event), at, -1,
    EntityType(self.getEntityTypeId()), self.flag(11), false)

proc setLeashHolder(self: Entity, id: EntityUniqueID) {.impl: "entity_setLeashHolder".} =
  self.setFlag(28, true)
  self.entityData.setInt64(0x26, id.id)
  self.entityData.markDirty(self.entityData.get(0x26))

proc feed(self: Entity, amount: int32) {.impl: "entity_feed".} =
  discard

proc reset(self: Entity) {.impl: "entity_reset".} =
  self.initialized = false
  if not self.level.isClientSide():
    Entity_initializeComponents(self, self.initMethod, self.initParams)
  self.initialized = true

proc getDimension(self: Entity): Dimension {.impl: "entity_getDimension".} =
  self.region.getDimension2()

proc resetRegion(self: Entity) {.impl: "entity_resetRegion".} =
  self.region = nil

proc intersects(self: Entity, a: Vec3, b: Vec3): bool {.impl: "entity_intersects".} =
  self.aabb.intersects(initAABB(a.x, a.y, a.z, b.x, b.y, b.z))

proc isPickable(self: Entity): bool {.impl: "entity_isPickable".} =
  false

proc isFishable(self: Entity): bool {.impl: "entity_isFishable".} =
  true

proc isPushable(self: Entity): bool {.impl: "entity_isPushable".} =
  false

proc isPushableByPiston(self: Entity): bool {.impl: "entity_isPushableByPiston".} =
  self.isPushable()

proc isShootable(self: Entity): bool {.impl: "entity_isShootable".} =
  false

proc awardKillScore(self: Entity, victim: Entity, score: int32) {.impl: "entity_awardKillScore".} =
  discard

proc shouldRender(self: Entity): bool {.impl: "entity_shouldRender".} =
  not self.isInvisible()

proc getAmbientSoundInterval(self: Entity): float32 {.impl: "entity_getAmbientSoundInterval".} =
  let d = self.description.ambientSoundInterval
  if d == nil: 0'f32 else: d.value

proc isCreativeModeAllowed(self: Entity): bool {.impl: "entity_isCreativeModeAllowed".} =
  false

proc isSurfaceMob(self: Entity): bool {.impl: "entity_isSurfaceMob".} =
  true

proc isTargetable(self: Entity): bool {.impl: "entity_isTargetable".} =
  true

proc getShadowHeightOffs(self: Entity): float32 {.impl: "entity_getShadowHeightOffs".} =
  self.height * 0.5'f32

proc getShadowRadius(self: Entity): float32 {.impl: "entity_getShadowRadius".} =
  self.width

proc isAlive(self: Entity): bool {.impl: "entity_isAlive".} =
  not self.removed

proc lerpTo(self: Entity, pos: Vec3, rot: Vec2, steps: int32) {.impl: "entity_lerpTo".} =
  self.setPos(pos)
  self.setRot(rot)

proc getPickRadius(self: Entity): float32 {.impl: "entity_getPickRadius".} =
  0.1

proc lerpMotion(self: Entity, velocity: Vec3) {.impl: "entity_lerpMotion".} =
  self.velocity = velocity

proc animateHurt(self: Entity) {.impl: "entity_animateHurt".} =
  discard

proc setEquippedSlot(self: Entity, slot: ArmorSlot, id: int32, aux: int32) {.impl: "entity_setEquippedSlot".} =
  discard

proc setEquippedSlot(self: Entity, slot: ArmorSlot, item: ItemInstance) {.impl: "entity_setEquippedSlotV2".} =
  discard

proc isSneaking(self: Entity): bool {.impl: "entity_isSneaking".} =
  false

proc lavaHurt(self: Entity) {.impl: "entity_lavaHurt".} =
  template rules: untyped = self.level.getGameRules()
  if not self.fireImmune:
    if rules.hasRule(ruleDestructive) and not rules.getBool(ruleDestructive):
      return
    let source = newEntityDamageSource(EntityDamageCause(8))
    if not self.isInvulnerableTo(source):
      discard self.hurtImpl(source, 4, true, false)

proc save(self: Entity, tag: CompoundTag): bool {.impl: "entity_save".} =
  let typeId = self.getEntityTypeId()
  if typeId == 1 or self.removed:
    return false
  tag.putInt("id", typeId)
  let list = newListTag()
  for (active, def) in self.definitionList.getDefinitionStack().items:
    list.add newStringTag("", (if active: "+" else: "-") & def.def.identifier.id)
  tag.put("definitions", list)
  self.saveWithoutId(tag)
  if self.containerComponent != nil: self.containerComponent.addAdditionalSaveData(tag)
  if self.explodeComponent != nil: self.explodeComponent[].addAdditionalSaveData(tag)
  if self.ageableComponent != nil: self.ageableComponent[].addAdditionalSaveData(tag)
  if self.breedableComponent != nil: self.breedableComponent.addAdditionalSaveData(tag)
  if self.breathableComponent != nil: self.breathableComponent.addAdditionalSaveData(tag)
  if self.projectileComponent != nil: self.projectileComponent.addAdditionalSaveData(tag)
  if self.mountTamingComponent != nil: self.mountTamingComponent[].addAdditionalSaveData(tag)
  if self.timerComponent != nil: self.timerComponent[].addAdditionalSaveData(tag)
  if self.npcComponent != nil: self.npcComponent[].addAdditionalSaveData(tag)
  if self.tradeableComponent != nil: self.tradeableComponent.addAdditionalSaveData(tag)
  if self.commandBlockComponent != nil: self.commandBlockComponent.addAdditionalSaveData(tag)
  if self.spawnEntityComponent != nil: self.spawnEntityComponent.addAdditionalSaveData(tag)
  true

proc saveLinks(self: Entity): ListTag {.impl: "entity_saveLinks".} =
  result = newListTag()
  for i in 0 ..< self.riderIDs.len:
    let c = newCompoundTag()
    c.putInt64("entityID", self.riderIDs[i].id)
    c.putInt("linkID", int32(i))
    result.add c

proc saveWithoutId(self: Entity, tag: CompoundTag) {.impl: "entity_saveWithoutId".} =
  tag.putInt64("UniqueID", self.uniqueID.id)
  var posList: ListTagFloatAdder
  discard posList.call(self.pos.x)
  discard posList.call(self.pos.y)
  discard posList.call(self.pos.z)
  tag.put("Pos", posList.tag)
  var rotList: ListTagFloatAdder
  discard rotList.call(self.rot.y)
  discard rotList.call(self.rot.x)
  tag.put("Rotation", rotList.tag)
  if not self.onGround:
    var motion: ListTagFloatAdder
    discard motion.call(self.velocity.x)
    discard motion.call(self.velocity.y)
    discard motion.call(self.velocity.z)
    tag.put("Motion", motion.tag)
  if (self.categories and 1) == 0:
    if self.getNameTag() != "":
      tag.putString("CustomName", self.getNameTag())
      tag.putBoolean("CustomNameVisible", self.canShowNameTag())
    tag.putInt("LastDimensionId", int32(self.dimensionId))
  tag.putFloat("FallDistance", self.fallDistance)
  tag.putShort("Fire", cast[int16](uint16(self.onFire and 0xffff)))
  tag.putBoolean("OnGround", self.onGround)
  tag.putBoolean("Invulnerable", self.invulnerable)
  tag.putInt("PortalCooldown", self.portalCooldown)
  tag.putBoolean("IsGlobal", self.global)
  tag.putBoolean("IsAutonomous", self.autonomous)
  if self.riders.len != 0:
    tag.put("LinksTag", self.saveLinks())
  self.saveEntityFlags(tag)
  self.addAdditionalSaveData(tag)

proc isRide(self: Entity): bool {.impl: "entity_isRide".} =
  self.riders.len != 0

proc saveEntityFlags(self: Entity, tag: CompoundTag) {.impl: "entity_saveEntityFlags".} =
  tag.putBoolean("LootDropped", self.lootDropped)
  tag.putByte("Color", uint8(Palette.fromByte(uint8(self.entityData.getInt8(3)) and 0xf)))
  tag.putInt("Strength", self.entityData.getInt(0x4b))
  tag.putInt("StrengthMax", self.entityData.getInt(0x4c))
  tag.putBoolean("Sheared", self.flag(29))
  tag.putInt64("OwnerNew", self.entityData.getInt64(5))
  tag.putBoolean("Sitting", self.flag(23))
  tag.putBoolean("IsBaby", self.flag(11))
  tag.putBoolean("IsTamed", self.flag(27))
  tag.putBoolean("IsAngry", self.flag(24))
  tag.putInt("Variant", self.entityData.getInt(2))
  tag.putInt("MarkVariant", self.entityData.getInt(0x2c))
  tag.putBoolean("Saddled", self.flag(8))
  tag.putBoolean("Chested", self.flag(34))
  tag.putBoolean("ShowBottom", self.flag(36))
  tag.putBoolean("IsGliding", self.flag(30))

proc getColor(self: Entity): PaletteColor {.impl: "entity_getColor".} =
  Palette.fromByte(uint8(self.entityData.getInt8(3)) and 0xf)

proc getStrengthMax(self: Entity): int32 {.impl: "entity_getStrengthMax".} =
  self.entityData.getInt(0x4c)

proc loadEntityFlags(self: Entity, tag: CompoundTag) {.impl: "entity_loadEntityFlags".} =
  self.lootDropped = tag.getBoolean("LootDropped")
  self.entityData.setByte(3, int8(Palette.fromByte(tag.getByte("Color"))))
  self.setStrength(tag.getInt("Strength"))
  self.setStrength(tag.getInt("StrengthMax"))
  self.setFlag(29, tag.getBoolean("Sheared"))
  if tag.contains("Sitting"):
    self.setSitting(tag.getBoolean("Sitting"))
  self.setFlag(11, tag.getBoolean("IsBaby"))
  self.setFlag(27, tag.getBoolean("IsTamed"))
  self.setFlag(24, tag.getBoolean("IsAngry"))
  self.setFlag(8, tag.getBoolean("Saddled"))
  self.setFlag(34, tag.getBoolean("Chested"))
  self.setFlag(36, tag.getBoolean("ShowBottom"))
  self.setFlag(30, tag.getBoolean("IsGliding"))
  if tag.contains("Owner"):
    self.setOwner(EntityUniqueID(id: int64(cast[uint32](tag.getInt("Owner")))))
  else:
    self.setOwner(EntityUniqueID(id: tag.getInt64("OwnerNew")))
  self.entityData.setInt(2, tag.getInt("Variant"))
  self.entityData.setInt(0x2c, tag.getInt("MarkVariant"))

proc convertOldSave(self: Entity, tag: CompoundTag) {.impl: "entity_convertOldSave".} =
  EntityLegacySaveConverter.convertSave(self, tag)
  self.description = self.definitionList.getDescription(true)

proc load(self: Entity, tag: CompoundTag): bool {.impl: "entity_load".} =
  if tag.contains("UniqueID"):
    if self.uniqueID.id == -1:
      self.uniqueID = EntityUniqueID(id: tag.getInt64("UniqueID"))
  self.loadEntityFlags(tag)
  let defs = tag.getList("definitions")
  if defs == nil:
    if not tag.isEmpty():
      EntityLegacySaveConverter.convertSave(self, tag)
      self.description = self.definitionList.getDescription(true)
  else:
    let n = defs.size()
    if 0 < n:
      let first = defs.get(0)
      if int32(first.getId()) == 8:

        let s = StringTag(first).data
        self.setBaseDefinition(s[min(1, s.len) .. ^1], true, false)
      for i in 1'i32 ..< n:
        let t = defs.get(i)
        if int32(t.getId()) == 8:
          let s = StringTag(t).data
          if s.len != 0:
            if s[0] == '+':
              self.definitionList.addDefinition(s[1 .. ^1])
            else:
              self.definitionList.removeDefinition(s[1 .. ^1])
      self.description = self.definitionList.getDescription(true)
      self.initializeComponents(self.initMethod, self.initParams)
      self.definitionList.clearChangedDescription()
  var posList = tag.getList("Pos")
  var motion = tag.getList("Motion")
  var rotList = tag.getList("Rotation")
  if posList == nil: posList = newListTag()
  if motion == nil: motion = newListTag()
  if rotList == nil: rotList = newListTag()
  if (self.categories and 1) == 0:
    if tag.contains("CustomName"):
      self.setNameTag(tag.getString("CustomName"))
      self.setNameTagVisible(if tag.contains("CustomNameVisible"): tag.getBoolean("CustomNameVisible") else: true)
    if tag.contains("LastDimensionId"):
      let dim = cast[uint32](tag.getInt("LastDimensionId"))
      if dim < 3:
        self.dimensionId = DimensionId(dim)
  self.velocity.x = motion.getFloat(0)
  self.velocity.y = motion.getFloat(1)
  self.velocity.z = motion.getFloat(2)
  if 10.0'f32 < abs(self.velocity.x): self.velocity.x = 0
  if 10.0'f32 < abs(self.velocity.y): self.velocity.y = 0
  if 10.0'f32 < abs(self.velocity.z): self.velocity.z = 0
  self.pos.x = posList.getFloat(0)
  let y = posList.getFloat(1)
  var cy = y
  cy = maxss(y, -5.0'f32)
  self.pos.y = if 266.0'f32 < y: 266.0'f32 else: cy
  self.pos.z = posList.getFloat(2)
  self.posPrev = self.pos
  self.posOld = self.pos
  self.unk9c = self.pos
  let yaw = float32(float64(rotList.getFloat(0)) mod 360.0)
  self.rot.y = yaw
  self.rotPrev.y = yaw
  let pitch = float32(float64(rotList.getFloat(1)) mod 360.0)
  self.rot.x = pitch
  self.rotPrev.x = pitch
  self.fallDistance = tag.getFloat("FallDistance")
  self.onFire = int32(tag.getShort("Fire"))
  self.onGround = tag.getBoolean("OnGround")
  self.invulnerable = tag.getBoolean("Invulnerable")
  self.portalCooldown = tag.getInt("PortalCooldown")
  self.global = tag.getBoolean("IsGlobal")
  self.autonomous = tag.getBoolean("IsAutonomous")
  self.setPos(self.pos)
  self.readAdditionalSaveData(tag)
  let d = self.description
  tryLoadComponent(d.inventory != nil, self.containerComponent, newContainerComponent(self), tag)
  tryLoadComponent(d.explode != nil, self.explodeComponent, makeRef(ExplodeComponent, self), tag)
  tryLoadComponent(d.ageable != nil, self.ageableComponent, makeRef(AgeableComponent, self), tag)
  tryLoadComponent(d.projectile != nil, self.projectileComponent, newProjectileComponent(self), tag)
  tryLoadComponent(d.tameMount != nil, self.mountTamingComponent, makeRef(MountTamingComponent, self), tag)
  tryLoadComponent(d.timer != nil, self.timerComponent, makeRef(TimerComponent, self), tag)
  tryLoadComponent(d.npc != nil, self.npcComponent, makeRef(NpcComponent, self), tag)
  tryLoadComponent(d.tradeTable != nil, self.tradeableComponent, newTradeableComponent(self), tag)
  tryLoadComponent(d.commandBlock != nil, self.commandBlockComponent, newCommandBlockComponent(self), tag)
  tryLoadComponent(d.spawnEntity != nil, self.spawnEntityComponent, newSpawnEntityComponent(self), tag)
  true

proc loadLinks(self: Entity, tag: CompoundTag, links: var seq[EntityLink]) {.impl: "entity_loadLinks".} =
  let t = tag.get("LinksTag")
  if t != nil:
    let list = ListTag(t)
    let n = list.size()
    for i in 0'i32 ..< n:
      let c = CompoundTag(list.get(i))
      let kind = if c.getInt("linkID") != 0: 2'u8 else: 1'u8
      let a = self.getUniqueID()
      links.add EntityLink(kind: kind, a: a, b: EntityUniqueID(id: c.getInt64("entityID")), immediate: false)

proc setChanged(self: Entity) {.impl: "entity_setChanged".} =
  self.changed = true

proc getEntityDataConst(self: Entity): lent SynchedEntityData {.impl: "entity_getEntityDataConst".} =
  self.entityData

proc acceptClientsideEntityData(self: Entity, player: Player, packet: SetEntityDataPacket): bool {.impl: "entity_acceptClientsideEntityData".} =
  false

proc queryEntityRenderer(self: Entity): int32 {.impl: "entity_queryEntityRenderer".} =
  0

proc spawnAtLocation(self: Entity, id: int32, count: int32): ItemEntity {.impl: "entity_spawnAtLocation".} =
  self.spawnAtLocation(id, count, 0'f32)

proc spawnAtLocation(self: Entity, id: int32, count: int32, yOffset: float32): ItemEntity {.impl: "entity_spawnAtLocationV2".} =
  self.spawnAtLocation(initItemInstance(id, count, 0), yOffset)

proc spawnAtLocation(self: Entity, fullBlock: FullBlock, count: int32): ItemEntity {.impl: "entity_spawnAtLocationV3".} =
  self.spawnAtLocation(fullBlock, count, 0'f32)

proc spawnAtLocation(self: Entity, fullBlock: FullBlock, count: int32, yOffset: float32): ItemEntity {.impl: "entity_spawnAtLocationV4".} =
  let item = Block.mBlocks[fullBlock.id.value].asItemInstance(self.region, initBlockPos(self.pos), int32(fullBlock.data))
  self.spawnAtLocation(item, yOffset)

proc spawnAtLocation(self: Entity, item: ItemInstance, yOffset: float32): ItemEntity {.impl: "entity_spawnAtLocationV5".} =
  let e = self.level.getSpawner()[].spawnItem(self.region, item, self,
    Vec3(x: self.pos.x, y: self.pos.y + yOffset, z: self.pos.z), 10)
  if e == nil: return nil
  result = ItemEntity(e)
  result.unkd14 = 10

proc isDebugging(self: Entity): bool {.impl: "entity_isDebugging".} =
  false

proc isOnFire(self: Entity): bool {.impl: "entity_isOnFire".} =
  if self.onFire < 1: self.flag(0) else: true

proc isOnMagma(self: Entity): bool {.impl: "entity_isOnMagma".} =
  self.onMagma

proc interactPreventDefault(self: Entity): bool {.impl: "entity_interactPreventDefault".} =
  false

proc canExistInPeaceful(self: Entity): bool {.impl: "entity_canExistInPeaceful".} =
  true

proc isInvisible(self: Entity): bool {.impl: "entity_isInvisible".} =
  self.flag(5)

proc canShowNameTag(self: Entity): bool {.impl: "entity_canShowNameTag".} =
  self.flag(14)

proc setNameTagVisible(self: Entity, value: bool) {.impl: "entity_setNameTagVisible".} =
  self.setFlag(14, value)

proc getNameTag(self: Entity): string {.impl: "entity_getNameTag".} =
  self.entityData.getString(4)

proc getFormattedNameTag(self: Entity): string {.impl: "entity_getFormattedNameTag".} =
  self.getNameTag()

proc setNameTag(self: Entity, name: string) {.impl: "entity_setNameTag".} =
  self.entityData.setString(4, name)
  if self.containerComponent != nil:
    self.containerComponent.container.setCustomName(name)

proc isImmobile(self: Entity): bool {.impl: "entity_isImmobile".} =
  if not self.immobile: self.flag(16) else: true

proc isSilent(self: Entity): bool {.impl: "entity_isSilent".} =
  self.flag(17)

proc getSourceUniqueID(self: Entity): EntityUniqueID {.impl: "entity_getSourceUniqueID".} =
  invalidID

proc getOwnerEntityType(self: Entity): EntityType {.impl: "entity_getOwnerEntityType".} =
  let e = self.level.fetchEntity(self.getSourceUniqueID(), false)
  if e.isNil: EntityType(1) else: EntityType(e.getEntityTypeId())

proc playStepSound(self: Entity, pos: BlockPos, blockId: int32) {.impl: "entity_playStepSound".} =
  if not Block.mBlocks[blockId].getMaterial().isLiquid():
    var sound = int32(self.region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value)
    if sound != int32(Block.mTopSnow.blockId.value):
      sound = blockId
    var p = self.getPos()
    p.y = p.y - self.heightOffset
    if not self.isSilent():
      self.level.playSound(self.region, LevelSoundEvent(2), p, sound,
        EntityType(self.getEntityTypeId()), self.flag(11), false)

proc playSynchronizedSound(self: Entity, event: LevelSoundEvent, pos: Vec3, data: int32, isGlobal: bool) {.impl: "entity_playSynchronizedSound".} =
  if not self.isSilent():
    self.level.broadcastSoundEvent(self.region, event, pos, data, EntityType(self.getEntityTypeId()), self.flag(11), isGlobal)

proc onSynchedDataUpdate(self: Entity, id: int32) {.impl: "entity_onSynchedDataUpdate".} =
  if id < 0x46:
    let u = cast[uint32](id - 0x27)
    if u < 0x11:
      if ((0x18001'u32 shr u) and 1) != 0:
        self.setSize(self.entityData.getFloat(0x36), self.entityData.getFloat(0x37))
        return
      if ((0xc0'u32 shr u) and 1) != 0:
        let kind = self.entityData.getInt8(0x2d)
        let size = self.entityData.getInt(0x2e)
        let perStrength = self.entityData.getInt(0x2f)
        if kind == -9 or size < 1:
          self.containerComponent = nil
          return
        self.containerComponent = newContainerComponent(self)
        self.containerComponent.rebuildContainer(ContainerType(kind), size, 0, false, perStrength)
        return
    if id != 4:
      return
  elif cast[uint32](id - 0x46) > 3:
    if id == 0x4e:
      self.hasLimitedLife = true
      self.limitedLife = self.entityData.getInt(0x4e)
    return
  if self.entityData.getInt8(0x46) < 1:
    self.commandBlockComponent = nil
  else:
    self.commandBlockComponent = newCommandBlockComponent(self)
    let command = self.entityData.getString(0x47)
    let output = self.entityData.getString(0x48)
    let track = self.entityData.getInt8(0x49)
    let name = self.entityData.getString(4)
    self.commandBlockComponent.onCommandBlockUpdate(command, output, 0 < track, name)

proc checkBlockCollisions(self: Entity) {.impl: "entity_checkBlockCollisions".} =
  self.checkBlockCollisions(self.aabb)

proc isInsideBorderBlock(self: Entity, grow: float32): bool {.impl: "entity_isInsideBorderBlock".} =
  let box = self.aabb.grow(Vec3(x: grow, y: grow, z: grow))
  let x0 = floorI(box.min.x + 0.0010000000474974513'f32)
  let y0 = floorI(box.min.y + 0.0010000000474974513'f32)
  let z0 = floorI(0.0010000000474974513'f32 + box.min.z)
  let x1 = floorI(box.max.x + -0.0010000000474974513'f32)
  let y1 = floorI(box.max.y + -0.0010000000474974513'f32)
  let z1 = floorI(-0.0010000000474974513'f32 + box.max.z)
  let area = initAABB(initVec3(BlockPos(x: x0, y: y0, z: z0)), initVec3(BlockPos(x: x1, y: y1, z: z1)))
  if self.region.hasChunksAt(area) and x0 <= x1 and z0 <= z1:
    for x in x0 .. x1:
      for z in z0 .. z1:
        if self.region.hasBorderBlock(BlockPos(x: x, y: 0, z: z)):
          return true
  false

proc checkBlockCollisions(self: Entity, box: AABB) {.impl: "entity_checkBlockCollisionsV2".} =
  self.insideBlockId = BlockID.AIR
  let x0 = floorI(box.min.x + 0.0010000000474974513'f32)
  let y0 = floorI(box.min.y + 0.0010000000474974513'f32)
  let z0 = floorI(0.0010000000474974513'f32 + box.min.z)
  let x1 = floorI(box.max.x + -0.0010000000474974513'f32)
  let y1 = floorI(box.max.y + -0.0010000000474974513'f32)
  let z1 = floorI(-0.0010000000474974513'f32 + box.max.z)
  let area = initAABB(initVec3(BlockPos(x: x0, y: y0, z: z0)), initVec3(BlockPos(x: x1, y: y1, z: z1)))
  if self.region.hasChunksAt(area) and x0 <= x1 and y0 <= y1:
    for x in x0 .. x1:
      if z0 <= z1:
        for y in y0 .. y1:
          for z in z0 .. z1:
            let bp = BlockPos(x: x, y: y, z: z)
            self.region.getBlock(bp).entityInside(self.region, bp, self)

proc setOnFire(self: Entity, seconds: int32) {.impl: "entity_setOnFire".} =
  if self.level != nil and self.isInWaterOrRain():
    return
  self.onFire = max(self.onFire, seconds * 20)

proc canAddRider(self: Entity, rider: Entity): bool {.impl: "entity_canAddRider".} =
  self.riders.len == 0

proc isRider(self: Entity, rider: Entity): bool {.impl: "entity_isRider".} =
  for r in self.riders:
    if same(r, rider):
      return true
  false

proc getRiderIndex(self: Entity, rider: Entity): int32 {.impl: "entity_getRiderIndex".} =
  for i, r in self.riders:
    if same(r, rider):
      return int32(i)
  -1

proc canBePulledIntoVehicle(self: Entity): bool {.impl: "entity_canBePulledIntoVehicle".} =
  false

proc inCaravan(self: Entity): bool {.impl: "entity_inCaravan".} =
  false

proc isLeashed(self: Entity): bool {.impl: "entity_isLeashed".} =
  self.flag(28)

proc getLeashHolder(self: Entity): EntityUniqueID {.impl: "entity_getLeashHolder".} =
  EntityUniqueID(id: self.entityData.getInt64(0x26))

proc getRenderLeashHolder(self: Entity): EntityUniqueID {.impl: "entity_getRenderLeashHolder".} =
  result = EntityUniqueID(id: self.entityData.getInt64(0x26))
  if result.id == 0 and self.leashRopeSystem != nil:
    result = self.leashRopeSystem.getEndPinEntity()

proc initializeLeashRopeSystem(self: Entity) {.impl: "entity_initializeLeashRopeSystem".} =
  let holder = self.level.fetchEntity(EntityUniqueID(id: self.entityData.getInt64(0x26)), false)
  if holder.isNil:
    self.leashRopeSystem = nil
  elif self.leashRopeSystem == nil:
    self.leashRopeSystem = newRopeSystem()
    let a = self.aabb.getCenter()
    let b = holder.aabb.getCenter()
    var params = initRopeParams(a, b, 3.5'f32)
    params.leadInit()
    self.leashRopeSystem.initialize(params)
  else:
    self.leashRopeSystem.initializePins(self.pos, holder.pos)

proc dropLeash(self: Entity, dropItem: bool, sendPacket: bool) {.impl: "entity_dropLeash".} =
  if self.flag(28):
    let holder = self.level.fetchEntity(EntityUniqueID(id: self.entityData.getInt64(0x26)), false)
    let packet = EntityEventPacket(unk4: 2, unk8: 1, runtimeId: self.runtimeID, eventId: 0x3f,
      data: int32(sendPacket))
    self.level.getPacketSender().sendBroadcast(packet)
    if not holder.isNil:
      if holder.getEntityTypeId() == 0x400058:
        if LeashFenceKnotEntity(holder).numberofAnimalsAttached() < 2:

          holder.remove()
          return
    self.setFlag(28, false)
    self.entityData.setInt64(0x26, 0)
    self.entityData.markDirty(self.entityData.get(0x26))
    if not self.level.isClientSide() and dropItem:
      discard self.spawnAtLocation(int32(Item.mLead.id), 1)

proc canBeLeashed(self: Entity): bool {.impl: "entity_canBeLeashed".} =
  if not self.flag(28): self.isLeashableType() else: false

proc tickLeash(self: Entity) {.impl: "entity_tickLeash".} =
  let holder = self.level.fetchEntity(EntityUniqueID(id: self.entityData.getInt64(0x26)), false)
  if not holder.isNil:
    if self.leashRopeSystem == nil or self.leashRopeSystem.isCut():
      self.initializeLeashRopeSystem()
  if self.leashRopeSystem != nil:
    if not self.leashRopeSystem.isDestroyed():
      self.leashRopeSystem.queueTick(self.region, self.leashRopeSystem)
    else:
      self.leashRopeSystem = nil

proc getAirSupply(self: Entity): int32 {.impl: "entity_getAirSupply".} =
  int32(self.entityData.getShort(7))

proc getTotalAirSupply(self: Entity): int32 {.impl: "entity_getTotalAirSupply".} =
  int32(self.entityData.getShort(0x2b))

proc getEyeHeight(self: Entity): float32 {.impl: "entity_getEyeHeight".} =
  self.height * 0.85'f32

proc getEyePos(self: Entity): Vec3 {.impl: "entity_getEyePos".} =
  Vec3(x: self.pos.x, y: self.pos.y + self.getEyeHeight(), z: self.pos.z)

proc sendMotionPacketIfNeeded(self: Entity) {.impl: "entity_sendMotionPacketIfNeeded".} =
  if self.sentPacketData != nil:
    let player = self.level.getPlayer(self.getControllingPlayer())
    if player.isNil:
      if self.level.isClientSide():
        return
    elif not player.isLocalPlayer():
      return
    let data = initMoveEntityPacketData(self)
    if data.distantEnough(self.sentPacketData[], self.getVelocity(), 1.0'f32):
      self.region.getDimension2().sendPacketForEntity(self,
        MoveEntityPacket(unk4: 2, unk8: 1, data: data), nil)
      self.sentPacketData[] = data
    let v = self.getVelocity()
    let dz = v.z - self.unkc0.z
    let dx = v.x - self.unkc0.x
    let dy = v.y - self.unkc0.y
    let d = dz * dz + dx * dx + dy * dy
    if not (d > 0.03999999910593033'f32):
      if not (d > 0.0'f32):
        return
      if zfNe(self.velocity.x, 0.0'f32):
        return
      if zfNe(self.velocity.y, 0.0'f32):
        return
      if zfNe(self.velocity.z, 0.0'f32):
        return
    self.unkc0 = self.velocity
    self.region.getDimension2().sendPacketForEntity(self,
      SetEntityMotionPacket(unk4: 2, unk8: 1, runtimeId: self.runtimeID, motion: self.getVelocity()), nil)

proc isAutoSendEnabled(self: Entity): bool {.impl: "entity_isAutoSendEnabled".} =
  self.sentPacketData != nil

proc sendMotionToServer(self: Entity, force: bool) {.impl: "entity_sendMotionToServer".} =
  if self.level.isClientSide():
    let data = initMoveEntityPacketData(self)
    if data.distantEnough(self.sentPacketData[], self.getVelocity(), 1.0'f32):
      if force:
        self.region.getDimension2().sendBroadcast(MoveEntityPacket(unk4: 2, unk8: 1, data: data), nil)
      self.sentPacketData[] = data
      self.level.getPacketSender().send(MoveEntityPacket(unk4: 2, unk8: 1, data: data))
    let v = self.getVelocity()
    let dz = v.z - self.unkc0.z
    let dx = v.x - self.unkc0.x
    let dy = v.y - self.unkc0.y
    let d = dz * dz + dx * dx + dy * dy
    if 0.03999999910593033'f32 < d or (0.0'f32 < d and zfEq(self.velocity.x, 0.0'f32) and
        zfEq(self.velocity.y, 0.0'f32) and zfEq(self.velocity.z, 0.0'f32)):

      self.level.getPacketSender().send(SetEntityMotionPacket(unk4: 2, unk8: 1))
      self.unkc0 = self.velocity

proc canSynchronizeNewEntity(self: Entity): bool {.impl: "entity_canSynchronizeNewEntity".} =
  true

proc setGlobal(self: Entity, value: bool) {.impl: "entity_setGlobal".} =
  self.global = value

proc isAutonomous(self: Entity): bool {.impl: "entity_isAutonomous".} =
  self.autonomous

proc setAutonomous(self: Entity, value: bool) {.impl: "entity_setAutonomous".} =
  self.autonomous = value

proc checkInsideBlocks(self: Entity, grow: float32) {.impl: "entity_checkInsideBlocks".} =
  let box = self.aabb.grow(Vec3(x: grow, y: grow, z: grow)).flooredCopy(0.001'f32, -0.001'f32)
  if self.region.hasChunksAt(self.aabb):
    for x in ftoi(box.min.x) .. ftoi(box.max.x):
      for y in ftoi(box.min.y) .. ftoi(box.max.y):
        for z in ftoi(box.min.z) .. ftoi(box.max.z):
          let bp = BlockPos(x: x, y: y, z: z)
          self.region.getBlock(bp).entityInside(self.region, bp, self)

proc pushOutOfBlocks(self: Entity, pos: Vec3) {.impl: "entity_pushOutOfBlocks".} =
  let bp = BlockPos(x: floorI(pos.x), y: floorI(pos.y), z: floorI(pos.z))
  let base = initVec3(bp)
  let fx = pos.x - base.x
  let fy = pos.y - base.y
  let fz = pos.z - base.z
  let id = self.region.getBlockID(bp)
  if Block.mPushesOutItems[id.value]:
    let west = Block.mPushesOutItems[self.region.getBlockID(BlockPos(x: bp.x - 1, y: bp.y, z: bp.z)).value]
    let east = Block.mPushesOutItems[self.region.getBlockID(BlockPos(x: bp.x + 1, y: bp.y, z: bp.z)).value]
    let down = Block.mPushesOutItems[self.region.getBlockID(BlockPos(x: bp.x, y: bp.y - 1, z: bp.z)).value]
    let up = Block.mPushesOutItems[self.region.getBlockID(BlockPos(x: bp.x, y: bp.y + 1, z: bp.z)).value]
    let north = Block.mPushesOutItems[self.region.getBlockID(BlockPos(x: bp.x, y: bp.y, z: bp.z - 1)).value]
    let south = Block.mPushesOutItems[self.region.getBlockID(BlockPos(x: bp.x, y: bp.y, z: bp.z + 1)).value]
    var best = if west: 9999.0'f32 else: fx
    var dir = if 9999.0'f32 <= fx or west: -1'i32 else: 0'i32
    best = if fx < 9999.0'f32: best else: 9999.0'f32
    if not east:
      if not (1.0'f32 - fx >= best):
        dir = 1
        best = 1.0'f32 - fx
    if not (fy >= best) and not down:
      dir = 2
      best = fy
    if not up and not (1.0'f32 - fy >= best):
      dir = 3
      best = 1.0'f32 - fy
    if not (fz >= best) and not north:
      dir = 4
      best = fz
    var final = 5'i32
    if best <= 1.0'f32 - fz:
      final = dir
    if south:
      final = dir
    let r = nextFloat(self.level.getRandom()) * 0.2'f32 + 0.1'f32
    case final
    of 0: self.velocity.x = -r
    of 1: self.velocity.x = r
    of 2: self.velocity.y = -r
    of 3:
      var shape = initAABB()
      if Block.mBlocks[id.value].getCollisionShape(shape, self.region, bp, nil):
        let b = shape.getBounds()
        if b.y <= 0.0'f32:
          self.velocity.y = r
        else:
          self.velocity.y = r * ((b.y - pos.y) + float32(floorI(pos.y)))
      else:
        self.velocity.y = r
    of 4: self.velocity.z = -r
    else: self.velocity.z = r

proc updateWaterState(self: Entity): bool {.impl: "entity_updateWaterState".} =
  if self.level.checkAndHandleMaterial(self.getHandleWaterAABB(), MaterialType(5), self):
    if self.ride.isNil and not self.inWater and not self.unk164:
      self.doWaterSplashEffect()
    self.fallDistance = 0
    self.inWater = true
    self.onFire = 0
    return true
  self.inWater = false
  if self.onFire < 1:
    return false
  let bp = initBlockPos(self.pos.x, self.aabb.min.y, self.pos.z)
  let fb = self.region.getBlockAndData(bp)
  if fb.id.value == Block.mCauldron.blockId.value:
    if CauldronBlock.MIN_FILL_LEVEL < CauldronBlock.getWaterLevel(fb.data):
      if not self.region.getLevel2().isClientSide():
        let be = CauldronBlockEntity(self.region.getBlockEntity(bp))
        let blk = CauldronBlock(be.getBlock())
        if MobEffect.getById(be.potionId) == nil:
          blk.setWaterLevel(self.region, bp, fb.data, int32(fb.data) - 1, self)
          self.fallDistance = 0
          self.inWater = true
          self.onFire = 0
  self.inWater

proc doWaterSplashEffect(self: Entity) {.impl: "entity_doWaterSplashEffect".} =
  let vx = self.velocity.x
  let vy = self.velocity.y
  let vz = self.velocity.z
  let center = self.aabb.getCenter()
  if not self.isSilent():
    var v = float32(sqrt(float64((vz * vz + vx * vx) * 0.2'f32 + vy * vy)) * 0.20000000298023224)
    v = minss(v, 1.0'f32)
    self.level.playSound(self.region, LevelSoundEvent(0x19), center, ftoi(v * 2147483648.0'f32),
      EntityType(self.getEntityTypeId()), self.flag(11), false)
  var w = self.width
  let fl = floor(self.aabb.min.y)
  if 0.0'f32 < 20.0'f32 * w + 1.0'f32:
    let y = 1.0'f32 + fl
    var i = 1'i32
    while true:
      let r1 = nextFloat(self.level.getRandom())
      w = self.width
      let r2 = nextFloat(self.level.getRandom())
      let p = Vec3(x: (r1 + -1.0'f32 + r1) * w + self.pos.x, y: y,
                   z: (r2 + -1.0'f32 + r2) * self.width + self.pos.z)
      discard self.level.addParticle(ParticleType(1), p, Vec3.ZERO, 0)
      let fi = float32(i)
      w = self.width
      inc i
      if fi >= w * 20.0'f32 + 1.0'f32:
        break
  if 0.0'f32 < w * 20.0'f32 + 1.0'f32:
    let y = fl + 1.0'f32
    var i = 1'i32
    while true:
      let r1 = nextFloat(self.level.getRandom())
      w = self.width
      let r2 = nextFloat(self.level.getRandom())
      let p = Vec3(x: (r1 + -1.0'f32 + r1) * w + self.pos.x, y: y,
                   z: (r2 + -1.0'f32 + r2) * self.width + self.pos.z)
      discard self.level.addParticle(ParticleType(0x15), p, Vec3.ZERO, 0)
      let fi = float32(i)
      inc i
      if fi >= self.width * 20.0'f32 + 1.0'f32:
        break

proc spawnTrailBubbles(self: Entity) {.impl: "entity_spawnTrailBubbles".} =
  if EntityClassTree.isInstanceOf(self, EntityType(0x400000)):
    if self.isInWater() and not self.onGround:
      discard self.level.addParticle(ParticleType(1), self.pos, Vec3.ZERO, 0)
      discard self.level.addParticle(ParticleType(1), self.pos, Vec3.ZERO, 0)
      discard self.level.addParticle(ParticleType(1), self.pos, Vec3.ZERO, 0)
      discard self.level.addParticle(ParticleType(1), self.pos, Vec3.ZERO, 0)

proc updateInsideBlock(self: Entity) {.impl: "entity_updateInsideBlock".} =
  if self.insideBlockId.value == Block.mPortal.blockId.value and
      self.insideBlockId.value != Block.mEndPortal.blockId.value:
    if self.portalCooldown < 1:
      if not self.level.isClientSide():
        if self.isAlive():
          let wait = self.getPortalWaitTime()
          let t = self.insidePortalTime
          self.insidePortalTime = t + 1
          if wait <= t:
            self.insidePortalTime = wait
            let dim = self.region.getDimensionId()
            self.portalCooldown = self.getPortalCooldown()
            self.changeDimension(DimensionId(if int32(dim) == 0: 1 else: 0))
    else:
      self.portalCooldown = self.getPortalCooldown()
  else:
    let t = self.insidePortalTime
    if 0 < t:
      self.insidePortalTime = if t < 4: 0'i32 else: t - 4
  if 0 < self.portalCooldown:
    self.portalCooldown = self.portalCooldown - 1
  if self.insideBlockId.value == Block.mCactus.blockId.value:
    let source = newEntityDamageByBlockSource(FullBlock(id: self.insideBlockId, data: 0), EntityDamageCause(1))
    if not self.isInvulnerableTo(source):
      discard self.hurtImpl(source, 1, true, false)

proc onBlockCollision(self: Entity, face: int32) {.impl: "entity_onBlockCollision".} =
  discard

proc enableAutoSendPosRot(self: Entity, enable: bool) {.impl: "entity_enableAutoSendPosRot".} =
  if enable:
    self.sentPacketData = new(MoveEntityPacketData)
  else:
    self.sentPacketData = nil

proc getHurtColor(self: Entity): Color {.impl: "entity_getHurtColor".} =
  self.hurtColor

proc getInterpolatedRidingPosition(self: Entity, alpha: float32): Vec3 {.impl: "entity_getInterpolatedRidingPosition".} =
  if self.ride.isNil:
    Vec3(x: (self.pos.x - self.posPrev.x) * alpha + self.posPrev.x,
         y: (self.pos.y - self.posPrev.y) * alpha + self.posPrev.y,
         z: (self.pos.z - self.posPrev.z) * alpha + self.posPrev.z)
  else:
    let base = self.ride.getInterpolatedRidingPosition(alpha)
    let seat = self.entityData.getVec3(0x39)
    let a = mthDegRad * self.ride.getInterpolatedBodyRot(alpha)
    let c = cos(a)
    let s = sin(-a)
    Vec3(x: seat.z * s + seat.x * c + base.x,
         y: base.y + seat.y,
         z: (seat.z * c - seat.x * s) + base.z)

proc getInterpolatedPosition2(self: Entity, alpha: float32): Vec3 {.impl: "entity_getInterpolatedPosition2".} =
  Vec3(x: (self.pos.x - self.posOld.x) * alpha + self.posOld.x,
       y: (self.pos.y - self.posOld.y) * alpha + self.posOld.y,
       z: (self.pos.z - self.posOld.z) * alpha + self.posOld.z)

proc getInterpolatedBodyRot(self: Entity, alpha: float32): float32 {.impl: "entity_getInterpolatedBodyRot".} =
  self.getInterpolatedRotation(alpha).y

proc buildForward(self: Entity): Vec3 {.impl: "entity_buildForward".} =
  Vec3.directionFromRotation(self.getRotation())

proc getHandleWaterAABB(self: Entity): AABB {.impl: "entity_getHandleWaterAABB".} =
  let lo = self.aabb.min.y + 0.4'f32
  let hi = self.aabb.max.y + -0.4'f32
  let box = initAABB(self.aabb.min.x, minss(hi, lo), self.aabb.min.z,
    self.aabb.max.x, maxss(hi, lo), self.aabb.max.z)
  box.shrink(Vec3(x: 0.001, y: 0.001, z: 0.001))

proc handleInsidePortal(self: Entity, pos: BlockPos) {.impl: "entity_handleInsidePortal".} =
  if not self.level.isClientSide():
    if self.insideBlockId.value != Block.mPortal.blockId.value:
      self.portalBlockPos = pos
  self.insideBlockId = Block.mPortal.blockId

proc getPortalCooldown(self: Entity): int32 {.impl: "entity_getPortalCooldown".} =
  300

proc getPortalWaitTime(self: Entity): int32 {.impl: "entity_getPortalWaitTime".} =
  0

proc getPortalEntranceAxis(self: Entity): int32 {.impl: "entity_getPortalEntranceAxis".} =
  self.portalEntranceAxis

proc getDimensionId(self: Entity): DimensionId {.impl: "entity_getDimensionId".} =
  self.dimensionId

proc canChangeDimensions(self: Entity): bool {.impl: "entity_canChangeDimensions".} =
  true

proc changeDimension(self: Entity, dimension: DimensionId) {.impl: "entity_changeDimension".} =
  self.level.entityChangeDimension(self, dimension)

proc changeDimension(self: Entity, packet: ChangeDimensionPacket) {.impl: "entity_changeDimensionV2".} =
  discard

proc getControllingPlayer(self: Entity): EntityUniqueID {.impl: "entity_getControllingPlayer".} =
  invalidID

proc getAgeableComponent(self: Entity): ref AgeableComponent {.impl: "entity_getAgeableComponent".} =
  self.ageableComponent

proc getAngryComponent(self: Entity): ref AngryComponent {.impl: "entity_getAngryComponent".} =
  self.angryComponent

proc getBehaviorComponent(self: Entity): ref BehaviorComponent {.impl: "entity_getBehaviorComponent".} =
  self.behaviorComponent

proc getBreathableComponent(self: Entity): BreathableComponent {.impl: "entity_getBreathableComponent".} =
  self.breathableComponent

proc getBreedableComponent(self: Entity): BreedableComponent {.impl: "entity_getBreedableComponent".} =
  self.breedableComponent

proc getExplodeComponent(self: Entity): ref ExplodeComponent {.impl: "entity_getExplodeComponent".} =
  self.explodeComponent

proc getTameableComponent(self: Entity): TameableComponent {.impl: "entity_getTameableComponent".} =
  self.tameableComponent

proc getLookAtComponent(self: Entity): ref LookAtComponent {.impl: "entity_getLookAtComponent".} =
  self.lookAtComponent

proc getTeleportComponent(self: Entity): ref TeleportComponent {.impl: "entity_getTeleportComponent".} =
  self.teleportComponent

proc getMountTamingComponent(self: Entity): ref MountTamingComponent {.impl: "entity_getMountTamingComponent".} =
  self.mountTamingComponent

proc getTimerComponent(self: Entity): ref TimerComponent {.impl: "entity_getTimerComponent".} =
  self.timerComponent

proc getInteractComponent(self: Entity): ref InteractComponent {.impl: "entity_getInteractComponent".} =
  self.interactComponent

proc getEquippableComponent(self: Entity): EquippableComponent {.impl: "entity_getEquippableComponent".} =
  self.equippableComponent

proc getHealableComponent(self: Entity): ref HealableComponent {.impl: "entity_getHealableComponent".} =
  self.healableComponent

proc getScaleByAgeComponent(self: Entity): ref ScaleByAgeComponent {.impl: "entity_getScaleByAgeComponent".} =
  self.scaleByAgeComponent

proc getRailMovementComponent(self: Entity): ref RailMovementComponent {.impl: "entity_getRailMovementComponent".} =
  self.railMovementComponent

proc getDamageSensorComponent(self: Entity): ref DamageSensorComponent {.impl: "entity_getDamageSensorComponent".} =
  self.damageSensorComponent

proc getLeashableComponent(self: Entity): LeashableComponent {.impl: "entity_getLeashableComponent".} =
  self.leashableComponent

proc getTransformationComponent(self: Entity): ref TransformationComponent {.impl: "entity_getTransformationComponent".} =
  self.transformationComponent

proc getNameableComponent(self: Entity): NameableComponent {.impl: "entity_getNameableComponent".} =
  self.nameableComponent

proc getHopperComponent(self: Entity): ref HopperComponent {.impl: "entity_getHopperComponent".} =
  self.hopperComponent

proc getCommandBlockComponent(self: Entity): CommandBlockComponent {.impl: "entity_getCommandBlockComponent".} =
  self.commandBlockComponent

proc getRailActivatorComponent(self: Entity): ref RailActivatorComponent {.impl: "entity_getRailActivatorComponent".} =
  self.railActivatorComponent

proc getNpcComponent(self: Entity): ref NpcComponent {.impl: "entity_getNpcComponent".} =
  self.npcComponent

proc getTripodCameraComponent(self: Entity): ref TripodCameraComponent {.impl: "entity_getTripodCameraComponent".} =
  self.tripodCameraComponent

proc getBossComponent(self: Entity): ref BossComponent {.impl: "entity_getBossComponent".} =
  self.bossComponent

proc getAgentCommandComponent(self: Entity): AgentCommandComponent {.impl: "entity_getAgentCommandComponent".} =
  self.agentCommandComponent

proc createBehaviorComponent(self: Entity) {.impl: "entity_createBehaviorComponent".} =
  if self.behaviorComponent == nil:
    self.behaviorComponent = makeRef(BehaviorComponent, self)

proc getTradeableComponent(self: Entity): TradeableComponent {.impl: "entity_getTradeableComponent".} =
  self.tradeableComponent

proc getShareableComponent(self: Entity): ref ShareableComponent {.impl: "entity_getShareableComponent".} =
  self.shareableComponent

proc getSpawnEntityComponent(self: Entity): SpawnEntityComponent {.impl: "entity_getSpawnEntityComponent".} =
  self.spawnEntityComponent

proc hasOutputSignal(self: Entity, side: int8): bool {.impl: "entity_hasOutputSignal".} =
  false

proc getOutputSignal(self: Entity): int32 {.impl: "entity_getOutputSignal".} =
  0

proc getShooterComponent(self: Entity): ShooterComponent {.impl: "entity_getShooterComponent".} =
  self.shooterComponent

proc openContainerComponent(self: Entity, player: Player) {.impl: "entity_openContainerComponent".} =
  if self.containerComponent != nil:
    discard self.containerComponent.openContainer(player)

proc useItem(self: Entity, item: var ItemInstance) {.impl: "entity_useItem".} =
  item.remove(1)

proc getDebugText(self: Entity, lines: var seq[string]) {.impl: "entity_getDebugText".} =
  const names = [
    "+ONFIRE", "+SNEAKING", "+RIDING", "+SPRINTING", "+USINGITEM", "+INVISIBLE", "+TEMPTED",
    "+INLOVE", "+SADDLED", "+POWERED", "+IGNITED", "+BABY", "+CONVERTING", "+CRITICAL",
    "+SHOWNAME", "", "+NOAI", "+SILENT", "+WALLCLIMBING", "", "", "", "+RESTING", "+SITTING",
    "+ANGRY", "+INTERESTED", "+CHARGED", "+TAMED", "+LEASHED", "+SHEARED", "+GLIDING", "+ELDER",
    "+MOVING", "+BREATHING", "+CHESTED", "+STACKABLE", "", "", "", "+IDLING"]
  lines.add "Entity type: " & GlobalScope.entityTypeToString(EntityType(self.getEntityTypeId()), EntityTypeNamespaceRules(0))
  lines.add "Position: " & self.getBlockOnPos().toString()
  lines.add "Synchronized Entity Data:"
  lines.add "Scale: " & Util.toString(self.entityData.getFloat(0x27))
  lines.add "Variant: " & $self.entityData.getInt(2)
  for i in 0 ..< 46:
    if self.flag(i) and i < names.len and names[i].len != 0:
      lines.add names[i]

proc setLastHitBB(self: Entity, pos: Vec3, radius: Vec3) {.impl: "entity_setLastHitBB".} =
  for i in 0 ..< self.subBBs.len:
    if self.subBBs[i].grow(radius).contains(pos):
      self.lastHitBB = addr self.subBBs[i]

proc getLootTable(self: Entity): LootTable {.impl: "entity_getLootTable".} =
  if self.description == nil or self.description.loot == nil:
    return nil
  self.level.getLootTables().lookupByName(self.description.loot.table, self.level.getServerResourcePackManager())

proc isWithinRestriction(self: Entity): bool {.impl: "entity_isWithinRestriction".} =
  let p = initBlockPos(self.getPos())
  let r = self.restrictRadius
  if zfNe(-1.0'f32, r):
    let dz = float32(self.restrictCenter.z -% p.z)
    let dx = float32(self.restrictCenter.x -% p.x)
    let dy = float32(self.restrictCenter.y -% p.y)
    return not (dz * dz + dx * dx + dy * dy >= r * r)
  true

proc isWithinRestriction(self: Entity, pos: BlockPos): bool {.impl: "entity_isWithinRestrictionV2".} =
  let r = self.restrictRadius
  if zfNe(-1.0'f32, r):
    let dz = float32(self.restrictCenter.z -% pos.z)
    let dx = float32(self.restrictCenter.x -% pos.x)
    let dy = float32(self.restrictCenter.y -% pos.y)
    return not (dz * dz + dx * dx + dy * dy >= r * r)
  true

proc hasRestriction(self: Entity): bool {.impl: "entity_hasRestriction".} =
  zfNe(self.restrictRadius, -1.0'f32)

proc restrictTo(self: Entity, center: BlockPos, radius: float32) {.impl: "entity_restrictTo".} =
  self.restrictCenter = center
  self.restrictRadius = radius

proc getRestrictCenter(self: Entity): BlockPos {.impl: "entity_getRestrictCenter".} =
  self.restrictCenter

proc getRestrictRadius(self: Entity): float32 {.impl: "entity_getRestrictRadius".} =
  self.restrictRadius

proc clearRestriction(self: Entity) {.impl: "entity_clearRestriction".} =
  self.restrictRadius = -1.0

proc getMapDecorationRotation(self: Entity): float32 {.impl: "entity_getMapDecorationRotation".} =
  self.getRotation().y

proc getRiderDecorationRotation(self: Entity, player: Player): float32 {.impl: "entity_getRiderDecorationRotation".} =
  player.getRotation().y

proc getYHeadRot(self: Entity): float32 {.impl: "entity_getYHeadRot".} =
  0

proc isWorldBuilder(self: Entity): bool {.impl: "entity_isWorldBuilder".} =
  false

proc isCreative(self: Entity): bool {.impl: "entity_isCreative".} =
  false

proc isAdventure(self: Entity): bool {.impl: "entity_isAdventure".} =
  false

proc add(self: Entity, item: var ItemInstance): bool {.impl: "entity_add".} =
  if self.containerComponent == nil: false
  else: self.containerComponent.addItem(self.region, item, 0, 1)

proc tryDrop*(self: Entity, item: ItemInstance, randomly: bool): bool =
  if not item.isNull():
    let y = self.getHeadHeight() + -0.2'f32
    let a = self.rot.y * mthDegRad
    let c = 0.15'f32 * cos(a)
    let s = sin(a) * 0.15'f32
    let p = self.getPos()
    let at = Vec3(x: (p.x - s) + self.velocity.x, y: y + p.y + self.velocity.y,
                  z: c + p.z + self.velocity.z)
    let e = ItemEntity(self.level.getSpawner()[].spawnItem(self.region, item, self, at, 0x28))
    if e == nil: return false
    e.setSourceEntity(self)
    e.rot = self.rot
    e.unkd14 = 10
    if randomly:
      let f = nextFloat(self.random)
      let half = 0.5'f32 * f
      let g = nextFloat(self.random)
      let ang = (g + g) * mthPi * mthSinScale
      e.velocity.x = f * -0.5'f32 * mthSinIdx(ftoi(ang))
      e.velocity.z = half * mthSinIdx(ftoi(ang + 16384.0'f32))
      e.velocity.y = 0.20000000298023224
    else:
      let yawI = self.rot.y * mthDegRad * mthSinScale
      let pitch = self.rot.x
      let cosPitch = mthSinIdx(ftoi(mthSinScale * mthDegRad * pitch + 16384.0'f32))
      e.velocity.x = mthSinIdx(ftoi(yawI)) * -0.30000001192092896'f32 * cosPitch
      e.velocity.z = mthSinIdx(ftoi(yawI + 16384.0'f32)) * 0.3'f32 * cosPitch
      e.velocity.y = -0.30000001192092896'f32 * mthSinIdx(ftoi(mthDegRad * pitch * mthSinScale))
      let f = nextFloat(self.random)
      let g = nextFloat(self.random) * 0.019999999552965164'f32
      let ang = (f + f) * mthPi * mthSinScale
      e.velocity.x = mthSinIdx(ftoi(16384.0'f32 + ang)) * g + e.velocity.x
      e.velocity.z = g * mthSinIdx(ftoi(ang)) + e.velocity.z
    result = true

proc drop(self: Entity, item: ItemInstance, randomly: bool) {.impl: "entity_drop".} =
  discard self.tryDrop(item, randomly)

proc tryDropTowards*(self: Entity, item: ItemInstance, target: Vec3): bool =
  let y = self.getHeadHeight() + -0.2'f32
  let a = self.rot.y * mthDegRad
  let c = 0.15'f32 * cos(a)
  let s = sin(a) * 0.15'f32
  let p = self.getPos()
  let bx = p.x - s
  let by = y + p.y
  let bz = c + p.z
  let e = ItemEntity(self.level.getSpawner()[].spawnItem(self.region, item, nil,
    Vec3(x: self.velocity.x + bx, y: self.velocity.y + by, z: self.velocity.z + bz), 0x28))
  if e == nil: return false
  e.unkd14 = 10
  let vy = (target.y - by) * 0.1'f32
  let vz = (target.z - bz) * 0.1'f32
  e.velocity.x = (target.x - bx) * 0.1'f32
  e.velocity.z = vz
  e.velocity.y = vy + 0.2'f32
  result = true

proc dropTowards(self: Entity, item: ItemInstance, target: Vec3) {.impl: "entity_dropTowards".} =
  discard self.tryDropTowards(item, target)

proc lovePartnerId(self: Entity): EntityUniqueID {.impl: "entity_lovePartnerId".} =
  self.lovePartnerID

proc setInLove(self: Entity, partner: Entity) {.impl: "entity_setInLove".} =
  if partner.isNil:
    self.lovePartnerID = invalidID
    self.setFlag(7, false)
  else:
    self.lovePartnerID = partner.getUniqueID()
    self.setFlag(7, true)

proc calcCenterPos(self: Entity): Vec3 {.impl: "entity_calcCenterPos".} =
  Vec3(x: self.pos.x, y: self.height * 0.5'f32 + self.aabb.min.y, z: self.pos.z)

proc startSeenByPlayer(self: Entity, player: Player) {.impl: "entity_startSeenByPlayer".} =
  discard

proc stopSeenByPlayer(self: Entity, player: Player) {.impl: "entity_stopSeenByPlayer".} =
  discard

proc hasEnoughFoodToBreed(self: Entity): bool {.impl: "entity_hasEnoughFoodToBreed".} =
  self.countFood(1)

proc countFood(self: Entity, threshold: int32): bool {.impl: "entity_countFood".} =
  let variant = self.entityData.getInt(2)
  if self.containerComponent != nil:
    let container = self.containerComponent.container
    if container.getContainerSize() < 1:
      return false
    let many = threshold *% 12
    var i = 0'i32
    while true:
      let it = container.getItem(i)
      if it.valid and it.item != nil and not it.isNull():
        let count = int32(it.count)
        if it.item == Item.mBread and threshold *% 3 <= count:
          return true
        if it.item == Item.mPotato and many <= count:
          return true
        if it.item == Item.mCarrot and many <= count:
          return true
        if variant == 0 and it.item == Item.mWheat and threshold *% 9 <= count:
          return true
      inc i
      if not (i < container.getContainerSize()):
        break
  false

proc hasExcessFood(self: Entity): bool {.impl: "entity_hasExcessFood".} =
  self.countFood(2)

proc wantsMoreFood(self: Entity): bool {.impl: "entity_wantsMoreFood".} =
  not self.countFood(if self.entityData.getInt(2) == 0: 5'i32 else: 1'i32)

proc doEnchantDamageEffects(self: Entity, attacker: Mob, target: Mob) {.impl: "entity_doEnchantDamageEffects".} =
  if (target.categories and 2) != 0:
    EnchantUtils.doPostHurtEffects(target, attacker)

proc getInteraction(self: Entity, player: Player, interaction: var EntityInteraction): bool {.impl: "entity_getInteraction".} =
  let held = player.getSelectedItem()
  if held.valid and held.item != nil and not held[].isNull() and held.item == Item.mDye_powder:
    let color = ClothBlock.getBlockDataForItemAuxValue(held[].getAuxValue())
    if self.description.dyeable != nil:
      if int32(Palette.fromByte(uint8(self.entityData.getInt8(3)) and 0xf)) != int32(color):
        interaction.setInteractText(self.description.dyeable.interactText)
        if interaction.shouldCapture():
          let entity {.cursor.} = self
          let user = player
          let dye = color
          interaction.capture(proc () {.closure, raises: [].} =
            var item = initItemInstance(user.getSelectedItem()[])
            if item.valid and item.item != nil and not item.isNull():
              user.useItem(item)
              user.setSelectedItem(item)
            entity.entityData.setByte(3, cast[int8](uint8(dye))))
        return true
  if self.interactComponent != nil and self.interactComponent[].getInteraction(player, interaction):
    return true
  if self.tameableComponent != nil and self.tameableComponent.getInteraction(player, interaction):
    return true
  if self.ageableComponent != nil and self.ageableComponent[].getInteraction(player, interaction):
    return true
  if self.healableComponent != nil and self.healableComponent[].getInteraction(player, interaction):
    return true
  if self.breedableComponent != nil and self.breedableComponent.getInteraction(player, interaction):
    return true
  if self.leashableComponent != nil and self.leashableComponent.getInteraction(player, interaction):
    return true
  if self.nameableComponent != nil and self.nameableComponent.getInteraction(player, interaction):
    return true
  if self.mountTamingComponent != nil and self.mountTamingComponent[].getInteraction(player, interaction):
    return true
  if self.rideableComponent != nil and self.rideableComponent[].getInteraction(player, interaction):
    return true
  if self.sitComponent != nil and self.sitComponent.getInteraction(player, interaction):
    return true
  if self.npcComponent != nil and self.npcComponent[].getInteraction(player, interaction):
    return true
  if self.tripodCameraComponent != nil and self.tripodCameraComponent[].getInteraction(player, interaction):
    return true
  if self.tradeableComponent != nil and self.tradeableComponent.getInteraction(player, interaction):
    return true
  if self.containerComponent != nil and self.description.inventory != nil and
      not self.description.inventory.private:
    if interaction.shouldCapture():
      let entity {.cursor.} = self
      let user = player
      interaction.capture(proc () {.closure, raises: [].} =
        entity.openContainerComponent(user))
    if EntityClassTree.isInstanceOf(self, EntityType(0x205300)):
      if not player.isSneaking():
        return true
    interaction.setInteractText("action.interact.opencontainer")
    return true
  if self.level.isClientSide():
    return player.getInteractText().len != 0
  false

proc setChainedDamageEffects(self: Entity, value: bool) {.impl: "entity_setChainedDamageEffects".} =
  self.chainedDamageEffects = value

proc getChainedDamageEffects(self: Entity): bool {.impl: "entity_getChainedDamageEffects".} =
  self.chainedDamageEffects

proc setCollidableMobNear(self: Entity, value: bool) {.impl: "entity_setCollidableMobNear".} =
  self.collidableMobNear = value

proc getTradeOffers(self: Entity): MerchantRecipeList {.impl: "entity_getTradeOffers".} =
  if self.tradeableComponent == nil: nil else: self.tradeableComponent.getOffers()

proc getSlotItems(self: Entity, slot: int32): seq[ItemInstance] {.impl: "entity_getSlotItems".} =
  if self.equippableComponent == nil:
    @[]
  else:
    self.equippableComponent.getSlot(slot)

proc setEquipFromPacket(self: Entity, packet: UpdateEquipPacket) {.impl: "entity_setEquipFromPacket".} =
  if self.equippableComponent == nil:
    self.equippableComponent = newEquippableComponent(self)
  self.equippableComponent.setDataFromPacket(packet)

proc createUpdateEquipPacket(self: Entity, containerId: int32): UpdateEquipPacket {.impl: "entity_createUpdateEquipPacket".} =
  if self.equippableComponent == nil:
    self.equippableComponent = newEquippableComponent(self)
  self.equippableComponent.createDataPacket(ContainerID(int32(cast[int8](containerId))))

proc setOffersFromPacket(self: Entity, packet: UpdateTradePacket) {.impl: "entity_setOffersFromPacket".} =
  if self.tradeableComponent == nil:
    self.tradeableComponent = newTradeableComponent(self)
  self.tradeableComponent.setDataFromPacket(packet)

proc createUpdateTradePacket(self: Entity, containerId: int32): UpdateTradePacket {.impl: "entity_createUpdateTradePacket".} =
  if self.tradeableComponent == nil:
    self.tradeableComponent = newTradeableComponent(self)
  self.tradeableComponent.createDataPacket(ContainerID(int32(cast[int8](containerId))))

proc getCollidableMobNear(self: Entity): bool {.impl: "entity_getCollidableMobNear".} =
  self.collidableMobNear

proc setCollidableMob(self: Entity, value: bool) {.impl: "entity_setCollidableMob".} =
  self.collidableMob = value

proc breaksFallingBlocks(self: Entity): bool {.impl: "entity_breaksFallingBlocks".} =
  false

proc setTradingPlayer(self: Entity, player: Player) {.impl: "entity_setTradingPlayer".} =
  var id = 0'i64
  if not player.isNil:
    id = player.getUniqueID().id
  self.entityData.setInt64(0x44, id)

proc getTradingPlayer(self: Entity): Player {.impl: "entity_getTradingPlayer".} =
  if self.level != nil:
    return self.level.getPlayer(EntityUniqueID(id: self.entityData.getInt64(0x44)))
  nil

proc isTrading(self: Entity): bool {.impl: "entity_isTrading".} =
  if self.level == nil: false
  else: not self.level.getPlayer(EntityUniqueID(id: self.entityData.getInt64(0x44))).isNil

proc pushBackActionEventToActionQueue(self: Entity, event: ActionEvent) {.impl: "entity_pushBackActionEventToActionQueue".} =
  self.ensureActionQueue()
  self.actionQueue[].pushBackActionEvent(event)

proc getNextActionEvent(self: Entity, event: var ActionEvent): bool {.impl: "entity_getNextActionEvent".} =
  self.ensureActionQueue()
  self.actionQueue[].getNextActionEvent(event)

proc clearActionQueue(self: Entity) {.impl: "entity_clearActionQueue".} =
  self.ensureActionQueue()
  self.actionQueue[].clearQueue()

proc setLimitedLife(self: Entity, ticks: int32) {.impl: "entity_setLimitedLife".} =
  self.hasLimitedLife = true
  self.limitedLife = ticks
  self.entityData.setInt(0x4e, ticks)

proc reloadHardcodedClient(self: Entity, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "entity_reloadHardcodedClient".} =
  discard
