import gamemath
import api
import game/achievements/progress
import game/inventory/containertrace
from game/inventory/fillingcontainer import tryDropDeathInventory

staticinit 981:
  template reg(a: var Attribute) =
    let name = a.name
    construct(a, name, a.redefinitionMode, a.syncable)
  reg Player.HUNGER
  reg Player.SATURATION
  reg Player.EXHAUSTION
  reg Player.level
  reg Player.EXPERIENCE

const
  playerSleepRotation = [90'f32, 0'f32, 270'f32, 180'f32]
  playerBedOffsetX = [0.5'f32, 0.1'f32, 0.5'f32, 0.9'f32]
  playerBedOffsetZ = [0.9'f32, 0.5'f32, 0.1'f32, 0.5'f32]

proc defineItem(d: var SynchedEntityData, item: DataItem) =
  if d.find(item.id) == nil:
    d.resizeToContain(item.id)
    d.items[item.id] = item
    d.minDirty = min(d.minDirty, item.id)
    d.maxDirty = max(d.maxDirty, item.id)

proc markDirty(d: var SynchedEntityData, item: DataItem) =
  item.dirty = true
  d.minDirty = min(d.minDirty, item.id)
  d.maxDirty = max(d.maxDirty, item.id)

proc setByte(d: var SynchedEntityData, id: uint16, v: int8) =
  let item = d.get(id)
  if item.kind == DataItemType.Byte and DataItemInt8(item).data != v:
    DataItemInt8(item).data = v
    d.markDirty(item)

proc setInt(d: var SynchedEntityData, id: uint16, v: int32) =
  let item = d.get(id)
  if item.kind == DataItemType.Int and DataItemInt(item).data != v:
    DataItemInt(item).data = v
    d.markDirty(item)

proc setString(d: var SynchedEntityData, id: uint16, v: string) =
  let item = d.get(id)
  if item.kind == DataItemType.String and DataItemString(item).data != v:
    DataItemString(item).data = v
    d.markDirty(item)

proc setPosItem(d: var SynchedEntityData, id: uint16, v: BlockPos) =
  let item = d.get(id)
  if item.kind == DataItemType.Pos and DataItemPos(item).data != v:
    DataItemPos(item).data = v
    d.markDirty(item)

proc bedFacing(data: uint8): uint32 =
  let st = Block.mBed.getBlockState(BlockStateBlockStates(0xc))
  let sh = (1'u32 - st.numBits) + st.endBit
  (uint32(data) shr (sh and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

let virtualAddLevels: proc (p: Player, n: int32) {.nimcall, raises: [].} = addLevels

proc truncToInt32(v: float32): int32 =
  if v >= -2147483648.0'f32 and v < 2147483648.0'f32:
    ftoi(v)
  else:
    low(int32)

proc addLevelsBody(self: Player, levels: int32): int32 =
  let current = ftoi(self.getAttribute(Player.level).getCurrentValue())
  let instance = self.getMutableAttribute(Player.level)
  if current +% levels < 0:
    instance.resetToMinValue()
    self.getMutableAttribute(Player.EXPERIENCE).resetToMinValue()
    self.unk11b8 = 0
    self.unk11bc = false
    self.unk11c0 = 7
  else:
    instance.addBuff(newInstantaneousAttributeBuff(float32(levels), AttributeBuffType(8)))
  let lvl = ftoi(self.getAttribute(Player.level).getCurrentValue())
  result = lvl *% 0x66666667
  if 0 < levels:
    result = (lvl div 5) *% 5
    if lvl == result and not (float32(self.unk11b8) >= float32(self.tickCount) + -100.0'f32):
      if lvl < 0x1f:
        result = truncToInt32(float32(lvl) * cast[float32](0x7ccccccc'u32))
      self.getLevel().broadcastSoundEvent(self.getRegion(), LevelSoundEvent(0x37), self.getAttachPos(EntityLocation(1)), result, EntityType(1), false, false)
      result = self.tickCount
      self.unk11b8 = self.tickCount
  self.unk11bc = true

proc getEntityTypeId(self: Player): int32 {.impl: "player_getEntityTypeId".} =
  0x13f

proc useNewAi(self: Player): bool {.impl: "player_useNewAi".} =
  false

proc startDestroying(self: Player) {.impl: "player_startDestroying".} =
  self.destroying = true

proc stopDestroying(self: Player) {.impl: "player_stopDestroying".} =
  self.destroying = false

proc displayChatMessage(self: Player, author: string, message: string) {.impl: "player_displayChatMessage".} =
  discard

proc getCurrentStructureFeature(self: Player): int32 {.impl: "player_getCurrentStructureFeature".} =
  0

proc displayClientMessage(self: Player, message: string) {.impl: "player_displayClientMessage".} =
  discard

proc displayLocalizableMessage(self: Player, message: string, params: seq[string], a2: bool) {.impl: "player_displayLocalizableMessage".} =
  discard

proc displayWhisperMessage(self: Player, author: string, message: string) {.impl: "player_displayWhisperMessage".} =
  discard

proc stopLoading(self: Player) {.impl: "player_stopLoading".} =
  discard

proc construct(self: Player, level: Level, packetSender: PacketSender, gameType: GameType, clientId: NetworkIdentifier, skin: SkinInfoData, uuid: MceUUID, certificate: Certificate, api: MinecraftApiApi) {.impl: "player_construct".} =
  construct(Mob(self), level)
  self.unkf98 = 0
  self.unkf9c = false
  self.unkf9d = false
  self.bobOld = 0
  self.bob = 0
  self.unkfac = false
  construct(self.abilities)
  self.clientId = clientId
  self.unk1068 = 0
  self.unk106c = 0
  self.uuid = uuid
  self.certificate = certificate
  self.unk1084 = -9999
  self.unk1088 = 0
  self.savedRideId = EntityUniqueID(id: -1)
  self.interactTargetId = EntityUniqueID(id: -1)
  self.unk109c = false
  self.unk10d0 = true
  construct(self.compassSprite)
  construct(self.clockSprite)
  self.skin = skin
  self.hasTeleportDestination = false
  self.unk1129 = false
  self.unk112a = false
  self.respawnDimensionId = DimensionId(3)
  self.unk1130 = false
  self.unk1131 = false
  construct(self.itemInUse)
  self.itemUseDuration = 0
  self.sleepTimer = 0
  self.packetSender = packetSender
  self.fieldOfViewModifier = 1.0
  self.unk1180 = 0
  self.positionMode = PlayerPositionMode(0)
  self.unk11a8 = 1
  self.respawnPosition = BlockPos(x: 0, y: -1, z: 0)
  self.forcedRespawn = false
  self.sleeping = false
  self.allPlayersSleeping = false
  self.savedPos = Vec3(x: 0, y: 0, z: 0)
  self.destroying = false
  self.gameType = gameType
  self.chunkRadius = 4
  self.mapIndex = 1
  self.elytraLoop = high(uint64)
  self.cooldowns = newSeq[int32](2)
  self.agentId = EntityUniqueID(id: -1)
  construct(self.skinAdjustments)
  self.categories = self.categories or 1
  self.unkf4 = 0x1e
  self.registerAttributes()
  if self.entityData.find(0x1b) == nil:
    self.entityData.defineItem(DataItemInt8(kind: DataItemType.Byte, id: 0x1b, dirty: true, data: 0))
  if self.entityData.find(0x1c) == nil:
    self.entityData.defineItem(DataItemInt(kind: DataItemType.Int, id: 0x1c, dirty: true, data: 0))
  if self.entityData.find(0x1d) == nil:
    self.entityData.defineItem(DataItemPos(kind: DataItemType.Pos, id: 0x1d, dirty: true, data: BlockPos(x: 0, y: 0, z: 0)))
  self.entityData.defineItem(DataItemString(kind: DataItemType.String, id: 0x28, dirty: true, data: ""))
  self.heightOffset = 1.62'f32
  self.setPlayerGameType(self.gameType)
  let spawn = self.level.getSharedSpawnPos()
  self.moveTo(Vec3(x: float32(spawn.x) + 0.5'f32, y: float32(spawn.y + 1), z: float32(spawn.z) + 0.5'f32), Vec2(x: 0, y: 0))
  self.inventory = newPlayerInventoryProxy(newInventory(self))
  self.hudContainerManagerModel = newHudContainerManagerModel(ContainerID(0x7b), self)
  self.inventory.init(self.hudContainerManagerModel)
  self.getLevel().getFixedInventory().addSizeChangeListener(addr self.inventory.sizeListener)
  self.enderChestInventory = newEnderChestContainer()
  self.registerElytraLoopSound()

proc registerAttributes(self: Player) {.impl: "player_registerAttributes".} =
  let attrs = self.attributes
  var instance = attrs[].registerAttribute(SharedAttributes.ATTACK_DAMAGE)
  instance.setRange(2.0'f32, 2.0'f32, 2.0'f32)
  instance = attrs[].registerAttribute(SharedAttributes.HEALTH)
  instance.setRange(0.0'f32, 20.0'f32, 20.0'f32)
  let hunger = attrs[].registerAttribute(Player.HUNGER)
  let exhaustion = attrs[].registerAttribute(Player.EXHAUSTION)
  let saturation = attrs[].registerAttribute(Player.SATURATION)
  let maxFood = float32(FoodConstants.MAX_FOOD)
  saturation.setRange(0.0'f32, FoodConstants.START_SATURATION, maxFood)
  instance = attrs[].registerAttribute(Player.level)
  instance.setDefaultValue(24791.0'f32, 1)
  instance = attrs[].registerAttribute(Player.EXPERIENCE)
  instance.setDefaultValue(1.0'f32, 1)
  hunger.setRange(0.0'f32, maxFood, maxFood)
  hunger.setDelegate(newHungerAttributeDelegate(hunger, self))
  exhaustion.setDefaultValue(FoodConstants.MAX_EXHAUSTION + 1.0'f32, 1)
  exhaustion.setDelegate(newExhaustionAttributeDelegate(exhaustion))
  exhaustion.registerListener(hunger)

proc registerElytraLoopSound(self: Player) {.impl: "player_registerElytraLoopSound".} =
  let self {.cursor.} = self
  let sound = self.getLevel().soundPlayer
  sound.unregisterLoop(self.elytraLoop)
  self.elytraLoop = sound.registerLoop("elytra.loop", proc (state: var LoopingSoundState) {.closure, raises: [].} =
    state.volume = 0
    state.pitch = 1.0'f32
    state.pos = self.getPos()
    let vx = self.velocity.x
    let vy = self.velocity.y
    let vz = self.velocity.z
    var volume = 0.0'f32
    if Mob(self).isGliding():
      let speed = (vz * vz + vx * vx) + vy * vy
      if speed >= 0.009999999776482582'f32:
        let scaled = speed * 0.25'f32
        volume = if 1.0'f32 < scaled: 1.0'f32 else: (if 0.0'f32 > scaled: 0.0'f32 else: scaled)
    state.volume = volume)

proc initializeComponents(self: Player, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "player_initializeComponents".} =
  Mob_initializeComponents(self, a0, a1)
  if not self.initialized:
    self.resetAttributes()
    self.bob = 0
    self.bobOld = 0
    self.swinging = false
    self.swingTime = 0
    self.score = 0
    self.unk11b8 = 0
    let never = cast[float32](0x7f7fffff'u32)
    self.handDropChance = [never, never]
    self.armorDropChance = [never, never, never, never]
    self.getMutableAttribute(Player.level).resetToMinValue()
    self.getMutableAttribute(Player.EXPERIENCE).resetToMinValue()
    self.unk11b8 = 0
    self.unk11bc = false
    self.unk11c0 = 7
    self.enchantmentSeed = int32(self.random.genrand_int32() shr 1)

proc resetPlayerLevel(self: Player) {.impl: "player_resetPlayerLevel".} =
  self.getMutableAttribute(Player.level).resetToMinValue()
  self.getMutableAttribute(Player.EXPERIENCE).resetToMinValue()
  self.unk11b8 = 0
  self.unk11bc = false
  self.unk11c0 = 7

proc getNewEnchantmentSeed(self: Player) {.impl: "player_getNewEnchantmentSeed".} =
  self.enchantmentSeed = int32(self.random.genrand_int32() shr 1)

proc reloadHardcoded(self: Player, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "player_reloadHardcoded".} =
  self.chunkPos = initChunkPos(self.pos)

proc destruct(self: Player) {.impl: "player_destruct".} =
  var mem = self.listeners
  var i = 0
  while i < mem.len:
    mem[i].onPlayerDestruction(self)
    for j in 0 ..< min(self.listeners.len, mem.len):
      mem[j] = self.listeners[j]
    inc i
  self.getLevel().soundPlayer.unregisterLoop(self.elytraLoop)
  self.deleteContainerManager()
  self.destroyRegion()
  self.hudContainerManagerModel = nil
  self.getLevel().getFixedInventory().removeSizeChangeListener(addr self.inventory.sizeListener)
  self.cooldowns = @[]
  self.listeners = @[]
  self.trackedBosses = @[]
  if self.enderChestInventory != nil:
    self.enderChestInventory.destruct()
  self.enderChestInventory = nil
  destruct(self.itemInUse)
  self.skin = nil
  if self.inventory != nil:
    self.inventory.destruct()
  self.inventory = nil
  self.containerManager = nil
  if self.ownedRegion != nil:
    self.ownedRegion.destruct()
  self.ownedRegion = nil
  if self.spawnChunkSource != nil:
    self.spawnChunkSource.destruct()
  self.spawnChunkSource = nil
  if self.chunkSource != nil:
    self.chunkSource.destruct()
  self.chunkSource = nil
  self.certificate = nil
  Mob_destruct(self)

proc getClientId(self: Player): NetworkIdentifier {.impl: "player_getClientId".} =
  self.clientId

proc getCertificate(self: Player): Certificate {.impl: "player_getCertificate".} =
  self.certificate

proc setFieldOfViewModifier(self: Player, value: float32) {.impl: "player_setFieldOfViewModifier".} =
  self.fieldOfViewModifier = value

proc isPositionRelevant(self: Player, dimension: DimensionId, pos: BlockPos): bool {.impl: "player_isPositionRelevant".} =
  false

proc isEntityRelevant(self: Player, entity: Entity): bool {.impl: "player_isEntityRelevant".} =
  false

proc getMapDecorationRotation(self: Player): float32 {.impl: "player_getMapDecorationRotation".} =
  if self.isRiding():
    self.getRide().getRiderDecorationRotation(self)
  else:
    self.yHeadRot

proc actuallyHurt(self: Player, a0: int32, a1: EntityDamageSource, a2: bool) {.impl: "player_actuallyHurt".} =
  if not self.isInvulnerableTo(a1):
    var damage = a0
    if a1.isEntitySource():
      let damager = a1.getDamagingEntity()
      if damager.hasCategory(EntityCategory(2)):
        let difficulty = int32(self.getLevel().getDifficulty())
        if difficulty == 3:
          damage = damage + ftoi(float32(damage) * 0.5'f32)
        elif difficulty == 1:
          damage = damage - ftoi(float32(damage) * 0.5'f32 + -0.5'f32)
    Mob_actuallyHurt(self, damage, a1, a2)

proc teleportTo(self: Player, a0: Vec3, a1: int32, a2: int32) {.impl: "player_teleportTo".} =
  let ox = self.pos.x
  let oy = self.pos.y
  let oz = self.pos.z
  Mob_teleportTo(self, a0, 0, 1)
  self.positionMode = PlayerPositionMode(2)
  let dx = ox - a0.x
  let dy = oy - a0.y
  let dz = oz - a0.z
  MinecraftEventing.fireEventPlayerTeleported(self, sqrt(dz * dz + dx * dx + dy * dy), MinecraftEventingTeleportationCause(a1), a2)
  MinecraftEventing.fireEventPlayerTransform(self)

proc registerTrackedBoss(self: Player, id: EntityUniqueID) {.impl: "player_registerTrackedBoss".} =
  self.trackedBosses.add(id)

proc unRegisterTrackedBoss(self: Player, id: EntityUniqueID) {.impl: "player_unRegisterTrackedBoss".} =
  var kept = newSeqOfCap[EntityUniqueID](self.trackedBosses.len)
  for boss in self.trackedBosses:
    if boss.id != id.id:
      kept.add(boss)
  self.trackedBosses = kept

proc getTrackedBosses(self: Player): var seq[EntityUniqueID] {.impl: "player_getTrackedBosses".} =
  self.trackedBosses

proc isCreative(self: Player): bool {.impl: "player_isCreative".} =
  int32(self.gameType) == 4 or int32(self.gameType) == 1

proc isSurvival(self: Player): bool {.impl: "player_isSurvival".} =
  let g = uint32(int32(self.gameType))
  if g < 4:
    ((0xd'u32 shr (g and 0xf)) and 1) != 0
  else:
    false

proc isAdventure(self: Player): bool {.impl: "player_isAdventure".} =
  int32(self.gameType) == 2

proc isViewer(self: Player): bool {.impl: "player_isViewer".} =
  (uint32(int32(self.gameType)) - 3'u32) < 2'u32

proc getSpeed(self: Player): float32 {.impl: "player_getSpeed".} =
  self.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()

proc getCapePos(self: Player, alpha: float32): Vec3 {.impl: "player_getCapePos".} =
  Vec3(x: (self.capePos.x - self.capePosOld.x) * alpha + self.capePosOld.x,
       y: (self.capePos.y - self.capePosOld.y) * alpha + self.capePosOld.y,
       z: (self.capePos.z - self.capePosOld.z) * alpha + self.capePosOld.z)

proc prepareRegion(self: Player, mainChunkSource: ChunkSource) {.impl: "player_prepareRegion".} =
  let radius = self.chunkRadius
  if self.chunkSource == nil:
    self.chunkSource = newPlayerChunkSource(self, mainChunkSource, radius shl 4, nil)
    let oldRegion = self.ownedRegion
    self.ownedRegion = newBlockSource(self.getLevel(), mainChunkSource.getDimension(), self.chunkSource, true, false)
    if oldRegion != nil:
      oldRegion.destruct()
    self.setRegion(self.ownedRegion)
    self.chunkSource.center(16.0'f32)
    self.chunkPos = initChunkPos(self.getPos())
    let oldSpawn = self.spawnChunkSource
    self.spawnChunkSource = newPlayerChunkSource(self, mainChunkSource, 0x50, nil)
    if oldSpawn != nil:
      oldSpawn.destruct()
  else:
    self.chunkSource.setRadius(radius shl 4)
  self.respawnDimensionId = self.getDimension().getId()

proc getChunkRadius(self: Player): int32 {.impl: "player_getChunkRadius".} =
  self.chunkRadius

proc destroyRegion(self: Player) {.impl: "player_destroyRegion".} =
  if self.chunkSource != nil:
    self.containerManager = nil
    self.level.onRegionDestroyed(self.getRegion())
    let oldSource = self.chunkSource
    self.chunkSource = nil
    oldSource.destruct()
  let oldRegion = self.ownedRegion
  self.ownedRegion = nil
  if oldRegion != nil:
    oldRegion.destruct()
  self.resetRegion()

proc setContainerManager(self: Player, manager: IContainerManager) {.impl: "player_setContainerManager".} =
  containerChanged(self, manager)
  self.containerManager = manager

proc suspendRegion(self: Player) {.impl: "player_suspendRegion".} =
  if self.chunkSource != nil:
    self.chunkSource.suspend()

proc fireWillChangeDimension(self: Player) {.impl: "player_fireWillChangeDimension".} =
  var mem = self.listeners
  var i = 0
  while i < mem.len:
    mem[i].onWillChangeDimension(self)
    for j in 0 ..< min(self.listeners.len, mem.len):
      mem[j] = self.listeners[j]
    inc i

proc fireDimensionChanged(self: Player) {.impl: "player_fireDimensionChanged".} =
  var mem = self.listeners
  var i = 0
  while i < mem.len:
    mem[i].onDimensionChanged(self)
    for j in 0 ..< min(self.listeners.len, mem.len):
      mem[j] = self.listeners[j]
    inc i

proc changeDimensionWithCredits(self: Player, dimension: DimensionId) {.impl: "player_changeDimensionWithCredits".} =
  discard

proc isSleeping(self: Player): bool {.impl: "player_isSleeping".} =
  self.sleeping

proc startSleepInBed(self: Player, pos: BlockPos): int32 {.impl: "player_startSleepInBed".} =
  if self.ownedRegion != nil:
    if not self.getLevel().isClientSide():
      if self.isSleeping():
        return 4
      if not self.isAlive():
        return 4
      if 3.0'f32 < abs(self.pos.x - float32(pos.x)):
        return 3
      if 4.0'f32 < abs(self.pos.y - float32(pos.y)):
        return 3
      if 3.0'f32 < abs(self.pos.z - float32(pos.z)):
        return 3
      if not self.getDimension().isNaturalDimension():
        return 1
      if self.getDimension().isDay():
        return 2
      let box = initAABB(float32(pos.x) + -8.0'f32, -5.0'f32 + float32(pos.y), -8.0'f32 + float32(pos.z),
                         float32(pos.x) + 8.0'f32, float32(pos.y) + 5.0'f32, float32(pos.z) + 8.0'f32)
      let found = self.ownedRegion.getEntities(EntityType(0xb00), box, nil)
      if found != nil and found[].len != 0:
        return 5
  if self.isRiding():
    self.stopRiding(true, false)
  self.setSize(0.2'f32, 0.2'f32)
  self.heightOffset = 0.2'f32
  if self.ownedRegion == nil or not self.ownedRegion.hasBlock(pos):
    self.setPos(Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.0625'f32, z: float32(pos.z) + 0.5'f32))
  else:
    let data = self.ownedRegion.getData(pos)
    let f = bedFacing(data)
    var ox: float32
    var oz: float32
    if f < 4:
      oz = playerBedOffsetZ[f]
      ox = playerBedOffsetX[f]
    else:
      oz = 0.5'f32
      ox = 0.5'f32
    self.setBedOffset(int32(f))
    self.setPos(Vec3(x: float32(pos.x) + ox, y: float32(pos.y) + 0.9375'f32, z: float32(pos.z) + oz))
  self.sleeping = true
  self.sleepTimer = 0
  self.bedPos = pos
  self.velocity = Vec3(x: 0, y: 0, z: 0)
  if not self.getLevel().isClientSide():
    self.getLevel().updateSleepingPlayerList()
  self.entityData.setPosItem(0x1d, self.bedPos)
  let flags = DataItemInt8(self.entityData.get(0x1b))
  let old = flags.data
  flags.data = old or 2
  if (old and 2) == 0:
    self.entityData.markDirty(self.entityData.get(0x1b))
  0

proc setBedOffset(self: Player, direction: int32) {.impl: "player_setBedOffset".} =
  self.bedOffset.x = 0
  self.bedOffset.z = 0
  case direction
  of 0:
    self.bedOffset.z = -1.8'f32
  of 1:
    self.bedOffset.x = 1.8'f32
  of 2:
    self.bedOffset.z = 1.8'f32
  of 3:
    self.bedOffset.x = -1.8'f32
  else:
    discard

proc stopSleepInBed(self: Player, a0: bool, a1: bool) {.impl: "player_stopSleepInBed".} =
  if self.isSleeping():
    self.setSize(0.6'f32, 1.8'f32)
    self.heightOffset = 1.62'f32
    var stand = self.bedPos
    if self.ownedRegion.getBlockID(self.bedPos).value == Block.mBed.blockId.value:
      BedBlock.setOccupied(self.getRegion(), self.bedPos, false)
      if not BedBlock.findStandUpPosition(self.getRegion(), self.bedPos, 0, stand):
        stand = BlockPos(x: self.bedPos.x, y: self.bedPos.y + 1, z: self.bedPos.z)
      self.setPos(Vec3(x: float32(stand.x) + 0.5'f32, y: self.heightOffset + 0.1'f32 + float32(stand.y), z: float32(stand.z) + 0.5'f32))
    self.sleeping = false
    if not self.getLevel().isClientSide() and a1:
      self.getLevel().updateSleepingPlayerList()
    self.sleepTimer = if a0: 0 else: 100
    self.respawnPosition = stand
    self.forcedRespawn = false
    self.getLevel().saveGameData()
    if self.spawnChunkSource != nil:
      self.spawnChunkSource.centerAt(initVec3(self.respawnPosition), 16.0'f32)
    let flags = DataItemInt8(self.entityData.get(0x1b))
    let old = flags.data
    flags.data = old and not 2'i8
    if (old and 2) != 0:
      self.entityData.markDirty(self.entityData.get(0x1b))
    self.allPlayersSleeping = false

proc setDefaultHeadHeight(self: Player) {.impl: "player_setDefaultHeadHeight".} =
  self.heightOffset = 1.62'f32

proc setRespawnPosition(self: Player, pos: BlockPos, forced: bool) {.impl: "player_setRespawnPosition".} =
  self.respawnPosition = pos
  self.forcedRespawn = forced
  self.getLevel().saveGameData()
  if self.spawnChunkSource != nil:
    self.spawnChunkSource.centerAt(initVec3(self.respawnPosition), 16.0'f32)

proc canStartSleepInBed(self: Player): bool {.impl: "player_canStartSleepInBed".} =
  let item = self.entityData.find(0x1b)
  if item == nil:
    false
  else:
    (DataItemInt8(item).data and 2) != 0

proc getSleepTimer(self: Player): int32 {.impl: "player_getSleepTimer".} =
  int32(self.sleepTimer)

proc setAllPlayersSleeping(self: Player) {.impl: "player_setAllPlayersSleeping".} =
  self.allPlayersSleeping = true

proc isSleepingLongEnough(self: Player): bool {.impl: "player_isSleepingLongEnough".} =
  if not self.isSleeping():
    false
  else:
    self.sleepTimer > 99

proc getSleepRotation(self: Player): float32 {.impl: "player_getSleepRotation".} =
  if not self.isSleeping():
    return 0.0
  let data = self.ownedRegion.getData(self.bedPos.x, self.bedPos.y, self.bedPos.z)
  let f = bedFacing(data)
  if f < 4:
    playerSleepRotation[f]
  else:
    0.0

proc checkBed(self: Player, a0: bool): bool {.impl: "player_checkBed".} =
  if a0:
    let region = newBlockSource(self.getLevel(), self.getDimension(), self.spawnChunkSource, true, false)
    result = region.getBlock(self.bedPos).isType(Block.mBed)
    region.destruct()
  else:
    result = self.ownedRegion.getBlock(self.bedPos).isType(Block.mBed)

proc setName(self: Player, name: string) {.impl: "player_setName".} =
  self.unkfb0 = name
  self.entityData.setString(4, name)

proc onSynchedDataUpdate(self: Player, a0: int32) {.impl: "player_onSynchedDataUpdate".} =
  Entity_onSynchedDataUpdate(self, a0)

proc moveView(self: Player) {.impl: "player_moveView".} =
  if self.chunkSource != nil and self.unk1131:
    self.chunkSource.center(16.0'f32)

proc normalTick(self: Player) {.impl: "player_normalTick".} =
  self.tickCooldowns()
  let sleepFlagItem = self.entityData.find(0x1b)
  let sleepFlag = sleepFlagItem != nil and (DataItemInt8(sleepFlagItem).data and 2) != 0
  if self.isSleeping() != sleepFlag:
    if not self.isSleeping():
      if self.canStartSleepInBed():
        self.bedPos = self.entityData.getPos(0x1d)
        discard self.startSleepInBed(self.bedPos)
    else:
      self.stopSleepInBed(true, true)
  if not self.isSleeping():
    if self.sleepTimer < 1:
      if self.destroying:
        if int32(self.getLevel().getHitResult().kind) == 0:
          self.swing()
    else:
      inc self.sleepTimer
      if self.sleepTimer > 0x6d:
        self.sleepTimer = 0
  else:
    inc self.sleepTimer
    if self.sleepTimer > 100:
      self.sleepTimer = 100
    if not self.getLevel().isClientSide():
      if not self.ownedRegion.getBlock(self.bedPos).isType(Block.mBed):
        self.stopSleepInBed(true, true)
      elif self.getDimension().isDay():
        self.stopSleepInBed(false, true)
  self.unkd4 = self.abilities.getBool(abilityNoclip)
  let before = self.getPos()
  Mob_normalTick(self)
  let after = self.getPos()
  self.applyExhaustion(Vec3(x: after.x - before.x, y: after.y - before.y, z: after.z - before.z))
  self.moveCape()
  if not self.getLevel().isClientSide() and self.isOnFire() and
      self.abilities.getBool(abilityInvulnerable) and not self.isInLava():
    self.onFire = 0
  self.updateInteraction()
  self.compassSprite.update(self, false)
  self.clockSprite.update(self, false)
  if self.velocity.y < 0.0'f32 and
      (self.bounceBlock.id.value != FullBlock.AIR.id.value or self.bounceBlock.data != FullBlock.AIR.data) and
      1.0'f32 <= self.pos.y - float32(self.bounceStartPos.y):
    let height = trunc(self.pos.y - float32(self.bounceStartPos.y))
    discard self.getEventing()
    MinecraftEventing.fireEventPlayerBounced(self, self.bounceBlock, ftoi(height))
    self.bounceBlock = FullBlock(id: BlockID(value: 0), data: 0)
  if self.elytraLoop == high(uint64):
    self.registerElytraLoopSound()
  self.positionMode = PlayerPositionMode(0)

proc tickCooldowns(self: Player) {.impl: "player_tickCooldowns".} =
  for c in self.cooldowns.mitems:
    if c > 0:
      dec c

proc applyExhaustion(self: Player, delta: Vec3) {.impl: "player_applyExhaustion".} =
  if not self.getLevel().isClientSide() and self.ride == nil:
    let flat = delta.z * delta.z + delta.x * delta.x
    let dist3 = round(sqrt(delta.y * delta.y + flat) * 100.0'f32)
    let dist2 = round(sqrt(flat) * 100.0'f32)
    var distance = ftoi(dist2)
    var factor: float32
    if self.isUnderLiquid(MaterialType(5)):
      if ftoi(dist3) < 1:
        return
      factor = FoodConstants.EXHAUSTION_SWIM
      distance = ftoi(dist3)
    elif self.isInWater():
      if distance < 1:
        return
      factor = FoodConstants.EXHAUSTION_SWIM
    else:
      if distance < 1:
        return
      if not self.onGround:
        return
      if self.isSprinting():
        factor = FoodConstants.EXHAUSTION_SPRINT
      else:
        factor = FoodConstants.EXHAUSTION_WALK
    self.causeFoodExhaustion(float32(distance) * 0.01'f32 * factor)

proc moveCape(self: Player) {.impl: "player_moveCape".} =
  let cx = self.capePos.x
  let cy = self.capePos.y
  let cz = self.capePos.z
  self.capePosOld = Vec3(x: cx, y: cy, z: cz)
  let dx = self.pos.x - cx
  var nx = cx
  var ny = cy
  var nz = cz
  if dx > 10.0'f32 or not (dx >= -10.0'f32):
    self.capePos.x = self.pos.x
    self.capePosOld.x = self.pos.x
    nx = self.pos.x
  let dz = self.pos.z - cz
  if not (dx >= -10.0'f32) or dz > 10.0'f32:
    self.capePos.z = self.pos.z
    self.capePosOld.z = self.pos.z
    nz = self.pos.z
  let dy = self.pos.y - cy
  if not (dx >= -10.0'f32) or dy > 10.0'f32:
    self.capePos.y = self.pos.y
    self.capePosOld.y = self.pos.y
    ny = self.pos.y
  self.capePos.x = nx + dx * 0.25'f32
  self.capePos.y = dy * 0.25'f32 + ny
  self.capePos.z = nz + dz * 0.25'f32

proc updateInteraction(self: Player) {.impl: "player_updateInteraction".} =
  let level = self.getLevel()
  var target: Entity
  if self.isLocalPlayer():
    target = level.getHitResult().entity
  else:
    target = level.fetchEntity(self.interactTargetId, false)
  let client = level.isClientSide()
  if target == nil:
    if client:
      level.getPacketSender().send(InteractPacket(unk4: 2, unk8: 1, action: 4, targetId: EntityRuntimeID(id: 0)))
      return
    let carried = self.getCarriedItem()
    if not carried.valid or carried.item == nil or carried[].isNull() or not carried.item.requiresInteract():
      self.entityData.setString(0x28, "")
    else:
      self.entityData.setString(0x28, carried.item.getInteractText(self))
  else:
    if client:
      level.getPacketSender().send(InteractPacket(unk4: 2, unk8: 1, action: 4, targetId: target.getRuntimeID()))
      return
    var interaction = initEntityInteraction(true)
    if not target.getInteraction(self, interaction):
      self.entityData.setString(0x28, "")
    else:
      self.entityData.setString(0x28, interaction.getInteractText())

proc isBouncing(self: Player): bool {.impl: "player_isBouncing".} =
  self.bounceBlock.id.value != FullBlock.AIR.id.value or self.bounceBlock.data != FullBlock.AIR.data

proc onBounceStarted(self: Player, a0: BlockPos, a1: FullBlock) {.impl: "player_onBounceStarted".} =
  self.bounceStartPos = a0
  self.bounceBlock = a1

proc getPlayerIndex(self: Player): int32 {.impl: "player_getPlayerIndex".} =
  self.entityData.getInt(0x1c)

proc setPlayerIndex(self: Player, index: int32) {.impl: "player_setPlayerIndex".} =
  self.entityData.setInt(0x1c, index)

proc isUsingItem(self: Player): bool {.impl: "player_isUsingItem".} =
  not self.itemInUse.isNull()

proc getItemInUse(self: Player): ptr ItemInstance {.impl: "player_getItemInUse".} =
  addr self.itemInUse

proc startUsingItem(self: Player, item: ItemInstance, duration: int32) {.impl: "player_startUsingItem".} =
  if not (item == self.itemInUse):
    discard self.itemInUse.assign(item)
    self.itemUseDuration = duration
    if not self.getLevel().isClientSide():
      self.setStatusFlag(EntityFlags(4), true)

proc stopUsingItem(self: Player) {.impl: "player_stopUsingItem".} =
  var carried = initItemInstance(self.getCarriedItem()[])
  if carried.valid and carried.item != nil:
    if not carried.isNull() and self.itemInUse.item != nil and carried.item == self.itemInUse.item:
      if MapItem.getMapId(self.itemInUse).id == MapItem.getMapId(carried).id:
        if int16(self.itemInUse.getAuxValue()) != int16(carried.getAuxValue()):
          if not self.itemInUse.item.uniqueAuxValues():
            carried.setAuxValue(int16(self.itemInUse.getAuxValue()))
            self.inventory.setSelectedItem(carried)
  self.itemInUse.setNull()
  self.itemUseDuration = 0
  if not self.getLevel().isClientSide():
    self.setStatusFlag(EntityFlags(4), false)

proc setSelectedItem(self: Player, item: ItemInstance) {.impl: "player_setSelectedItem".} =
  self.inventory.setSelectedItem(item)

proc releaseUsingItem(self: Player) {.impl: "player_releaseUsingItem".} =
  if not self.itemInUse.isNull():
    self.itemInUse.releaseUsing(self, self.itemUseDuration)
  self.stopUsingItem()

proc feed(self: Player, amount: int32) {.impl: "player_feed".} =
  let packet = EntityEventPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), eventId: 0x39, data: amount)
  self.getLevel().getPacketSender().send(packet)

proc completeUsingItem(self: Player) {.impl: "player_completeUsingItem".} =
  if self.itemInUse.isNull():
    return
  self.feed(int32(self.itemInUse.item.id))
  let selected = self.inventory.getSelectedItem()
  var matches = false
  if selected.valid and selected.item != nil and not selected[].isNull():
    matches = self.itemInUse.matches(selected[])
  self.itemInUse.useTimeDepleted(self.getLevel(), self)
  if selected.valid and selected.item != nil and not selected[].isNull():
    selected[].startCoolDown(self)
  if matches and int32(self.inventory.getSelectedContainerId()) != 0x7b:
    self.inventory.setSelectedItem(self.itemInUse)
    if not selected.valid or selected.item == nil or selected[].isNull():
      let slot = self.inventory.getSelectedSlot()
      self.inventory.clearSlot(slot.slot, slot.containerId)
  self.stopUsingItem()

proc getSelectedItem(self: Player): ptr ItemInstance {.impl: "player_getSelectedItem".} =
  self.inventory.getSelectedItem()

proc getSupplies(self: Player): PlayerInventoryProxy {.impl: "player_getSupplies".} =
  self.inventory

proc useItem(self: Player, item: var ItemInstance) {.impl: "player_useItem".} =
  if not self.abilities.getBool(abilityInstabuild):
    item.remove(1)

proc getItemUseDuration(self: Player): int32 {.impl: "player_getItemUseDuration".} =
  self.itemUseDuration

proc getItemUseStartupProgress(self: Player): float32 {.impl: "player_getItemUseStartupProgress".} =
  if self.itemInUse.isNull():
    return 0.0'f32
  let left = self.itemUseDuration - 0x19
  if left == 0 or self.itemUseDuration < 0x19:
    1.0'f32
  else:
    1.0'f32 - float32(left) / float32(self.itemInUse.getMaxUseDuration() - 0x19)

proc getItemUseIntervalProgress(self: Player): float32 {.impl: "player_getItemUseIntervalProgress".} =
  if self.itemInUse.isNull():
    0.0'f32
  elif self.itemUseDuration - 0x19 < 0:
    float32(self.itemUseDuration mod 4) * 0.25'f32
  else:
    0.0'f32

proc getTicksUsingItem(self: Player): int32 {.impl: "player_getTicksUsingItem".} =
  if self.itemInUse.isNull():
    0
  else:
    self.itemInUse.getMaxUseDuration() - self.itemUseDuration

proc travel(self: Player, a0: float32, a1: float32) {.impl: "player_travel".} =
  let oldX = self.pos.x
  let oldY = self.pos.y
  let oldZ = self.pos.z
  if not self.abilities.isFlying():
    let gliding = self.isGliding()
    Mob_travel(self, a0, a1)
    if gliding and self.onGround:
      self.setStatusFlag(EntityFlags(0x1e), false)
      self.setSize(self.description.collisionBox.width, self.description.collisionBox.height)
      if self.level.isClientSide():
        self.getLevel().getPacketSender().send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0),
          face: 0, action: 0x10, runtimeId: self.getRuntimeID()))
  else:
    let oldVelocityY = self.velocity.y
    let oldFlightSpeed = self.flightSpeed
    let flySpeed = self.abilities.getFloat(abilityFlySpeed)
    let boost = if self.isSprinting(): 2.0'f32 else: 1.0'f32
    self.flightSpeed = boost * flySpeed
    Mob_travel(self, a0, a1)
    self.velocity.y = oldVelocityY * 0.6'f32
    self.flightSpeed = oldFlightSpeed
    self.fallDistance = 0
    if self.isGliding():
      self.setStatusFlag(EntityFlags(0x1e), false)
      self.setSize(self.description.collisionBox.width, self.description.collisionBox.height)
      if self.level.isClientSide():
        self.getLevel().getPacketSender().send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0),
          face: 0, action: 0x10, runtimeId: self.getRuntimeID()))
  self.checkMovementStats(Vec3(x: self.pos.x - oldX, y: self.pos.y - oldY, z: self.pos.z - oldZ))

proc stopGliding(self: Player) {.impl: "player_stopGliding".} =
  self.setStatusFlag(EntityFlags(0x1e), false)
  self.setSize(self.description.collisionBox.width, self.description.collisionBox.height)

proc checkMovementStats(self: Player, delta: Vec3) {.impl: "player_checkMovementStats".} =
  discard

proc causeFoodExhaustion(self: Player, amount: float32) {.impl: "player_causeFoodExhaustion".} =
  if not self.getLevel().isClientSide():
    if not self.isCreative():
      self.getMutableAttribute(Player.EXHAUSTION).addBuff(newInstantaneousAttributeBuff(amount, AttributeBuffType(8)))

proc handleJumpEffects(self: Player) {.impl: "player_handleJumpEffects".} =
  if not self.getLevel().isClientSide():
    if self.isSprinting():
      self.causeFoodExhaustion(FoodConstants.EXHAUSTION_SPRINT_JUMP)
    else:
      self.causeFoodExhaustion(FoodConstants.EXHAUSTION_JUMP)

proc jumpFromGround(self: Player) {.impl: "player_jumpFromGround".} =
  Mob_jumpFromGround(self)
  if not self.getLevel().isClientSide():
    if not self.getLevel().isClientSide():
      if self.isSprinting():
        self.causeFoodExhaustion(FoodConstants.EXHAUSTION_SPRINT_JUMP)
      else:
        self.causeFoodExhaustion(FoodConstants.EXHAUSTION_JUMP)
  else:
    self.packetSender.send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), face: 0,
                                              action: 8, runtimeId: self.getRuntimeID()))

proc isImmobile(self: Player): bool {.impl: "player_isImmobile".} =
  Mob_isImmobile(self) or self.isSleeping()

proc deleteContainerManager(self: Player) {.impl: "player_deleteContainerManager".} =
  containerChanged(self, nil)
  self.containerManager = nil

proc resetRot(self: Player) {.impl: "player_resetRot".} =
  discard

proc resetPos(self: Player, a0: bool) {.impl: "player_resetPos".} =
  self.velocity.y = 0
  self.velocity.x = 0
  self.rot.x = 0
  self.velocity.z = 0
  self.interpolator.stop()
  if not self.isSleeping():
    self.heightOffset = 1.62'f32
    self.setSize(0.6'f32, 1.8'f32)
    self.setInvisible(self.hasEffect(MobEffect.INVISIBILITY))
  self.immobile = false
  if a0:
    self.removeAllEffects()
    self.getMutableAttribute(SharedAttributes.HEALTH).resetToMaxValue()
    self.getMutableAttribute(Player.HUNGER).resetToDefaultValue()
    self.getMutableAttribute(Player.EXHAUSTION).resetToDefaultValue()
    self.getMutableAttribute(Player.SATURATION).resetToDefaultValue()
    self.setStatusFlag(EntityFlags(0x1e), false)
    if not self.getLevel().getGameRules().getBool(gameRuleKeepInventory):
      self.getMutableAttribute(Player.level).resetToMinValue()
      self.getMutableAttribute(Player.EXPERIENCE).resetToMinValue()
      self.unk11b8 = 0
      self.unk11bc = false
      self.unk11c0 = 7
      self.score = 0
    self.onFire = 0
    self.deathTime = 0
    self.sleeping = false
    self.fallDistance = 0
    if not self.getLevel().isClientSide():
      self.getLevel().broadcastEntityEvent(self, EntityEvent(0x12), 0)
    self.setInvisible(false)

proc updateAi(self: Player) {.impl: "player_updateAi".} =
  self.updateAttackAnim()

proc aiStep(self: Player) {.impl: "player_aiStep".} =
  self.inventory.tick()
  self.bobOld = self.bob
  let moveSpeed = self.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED)
  if not self.getLevel().isClientSide():
    moveSpeed.setDefaultValue(self.abilities.getFloat(abilityWalkSpeed), 2)
  self.flightSpeed = 0.02'f32
  if self.isSprinting():
    self.flightSpeed = self.flightSpeed + 0.006'f32
  self.setSpeed(moveSpeed.getCurrentValue())
  let motionX = self.velocity.x
  let motionZ = self.velocity.z
  var tilt = arctan(self.velocity.y * -0.2'f32)
  var speed: float32
  if not self.onGround or self.getHealth() < 1:
    speed = 0.0'f32
  else:
    speed = sqrt(motionZ * motionZ + motionX * motionX)
    speed = minss(speed, 0.1'f32)
  if not self.onGround and self.getHealth() > 0:
    tilt = tilt * 15.0'f32
  else:
    tilt = 0.0'f32
  self.bob = (speed - self.bob) * 0.4'f32 + self.bob
  self.unkd14 = (tilt - self.unkd14) * 0.8'f32 + self.unkd14
  if not self.getLevel().isClientSide() and self.getHealth() > 0:
    var area: AABB
    if not self.isRiding() or self.getRide().isRemoved():
      area = self.aabb.grow(Vec3(x: 1.0'f32, y: 0.5'f32, z: 1.0'f32))
    else:
      area = self.aabb.merge(self.getRide().aabb).grow(Vec3(x: 1.0'f32, y: 0.0'f32, z: 1.0'f32))
    let nearby = self.ownedRegion.getEntities(self, area)
    var i = 0
    while i < nearby[].len:
      let other = nearby[][i]
      if not other.isRemoved() and self.isEntityRelevant(other):
        other.playerTouch(self)
      inc i
  self.updateTrackedBosses()

proc touch(self: Player, entity: Entity) {.impl: "player_touch".} =
  if self.isEntityRelevant(entity):
    entity.playerTouch(self)

proc updateTrackedBosses(self: Player) {.impl: "player_updateTrackedBosses".} =
  var missing: seq[EntityUniqueID]
  for boss in self.trackedBosses:
    if self.level.fetchEntity(boss, false) == nil:
      missing.add(boss)
  for boss in missing:
    self.unRegisterTrackedBoss(boss)
    self.level.broadcastBossEvent(BossEventUpdateType(2), nil)

proc getScore(self: Player): int32 {.impl: "player_getScore".} =
  self.score

proc die(self: Player, a0: EntityDamageSource) {.impl: "player_die".} =
  Mob_die(self, a0)
  if self.isRiding():
    self.stopRiding(true, false)
  self.getLevel().onPlayerDeath(self, a0)
  self.setSize(0.2'f32, 0.2'f32)
  self.setPos(self.pos)
  self.velocity.y = 0.1'f32
  if not self.getLevel().getGameRules().getBool(gameRuleKeepInventory):
    let client = self.getLevel().isClientSide()
    var complete = true
    if not client and (self of ServerPlayer or self of LocalPlayer):
      complete = self.inventory.tryDropDeathInventory()
    else:
      self.inventory.dropAll(client)
    if complete: discard self.inventory.clearInventory(-1)
    self.sendInventory()
  self.getMutableAttribute(SharedAttributes.HEALTH).removeBuffs()
  if a0.isEntitySource():
    let angle = (self.rot.y + self.hurtDir) * Math.DEGRAD * Math.mSinScale
    self.velocity.x = Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff] * -0.1'f32
    self.velocity.z = -0.1'f32 * Math.mSin[ftoi(angle) and 0xffff]
  else:
    self.velocity.x = 0.0'f32
    self.velocity.z = 0.0'f32

proc awardKillScore(self: Player, a0: Entity, a1: int32) {.impl: "player_awardKillScore".} =
  self.score += a1

proc isShootable(self: Player): bool {.impl: "player_isShootable".} =
  true

proc isInCreativeMode(self: Player): bool {.impl: "player_isInCreativeMode".} =
  int32(self.gameType) == 1

proc isCreativeModeAllowed(self: Player): bool {.impl: "player_isCreativeModeAllowed".} =
  true

proc isInTrialMode(self: Player): bool {.impl: "player_isInTrialMode".} =
  false

proc getAllHand(self: Player): seq[ptr ItemInstance] {.impl: "player_getAllHand".} =
  let carried = self.getCarriedItem()
  if carried[].valid and carried[].item != nil and not carried[].isNull():
    result.add(carried)
  if not self.hand[1].isNull():
    result.add(addr self.hand[1])

proc getAllEquipment(self: Player): seq[ptr ItemInstance] {.impl: "player_getAllEquipment".} =
  let carried = self.getCarriedItem()
  if carried[].valid and carried[].item != nil and not carried[].isNull():
    result.add(carried)
  if not self.hand[1].isNull():
    result.add(addr self.hand[1])
  for i in 0 ..< 4:
    if not self.armor[i].isNull():
      result.add(addr self.armor[i])

proc add(self: Player, item: var ItemInstance): bool {.impl: "player_add".} =
  self.inventory.add(item, true)

proc getDestroySpeed(self: Player, a0: Block): float32 {.impl: "player_getDestroySpeed".} =
  var speed = self.inventory.getSelectedItem()[].getDestroySpeed(a0)
  if self.hasEffect(MobEffect.DIG_SPEED):
    let amplifier = self.getEffect(MobEffect.DIG_SPEED)[].getAmplifier()
    speed = speed * (float32(amplifier + 1) * 0.2'f32 + 1.0'f32)
  if self.hasEffect(MobEffect.DIG_SLOWDOWN):
    let amplifier = self.getEffect(MobEffect.DIG_SLOWDOWN)[].getAmplifier()
    speed = float32(float64(speed) * pow(float64(0.3'f32), float64(amplifier + 1)))
  var skip: bool
  if self.ride == nil:
    skip = self.onGround or self.abilities.isFlying()
  else:
    skip = self.ride.onGround
  if not skip:
    speed = speed * 0.2'f32
  if self.isUnderLiquid(MaterialType(5)):
    let enchanted = EnchantUtils.getRandomItemWith(8, self, EquipmentFilter(3))
    var hasItem = false
    if enchanted != nil and enchanted[].valid and enchanted[].item != nil:
      hasItem = not enchanted[].isNull()
    if not hasItem:
      speed = speed * 0.2'f32
  speed

proc getItemDestroySpeed(self: Player, a0: Block): float32 {.impl: "player_getItemDestroySpeed".} =
  self.inventory.getSelectedItem()[].getDestroySpeed(a0)

proc getDestroyProgress(self: Player, a0: Block): float32 {.impl: "player_getDestroyProgress".} =
  if 0.0'f32 <= a0.getDestroySpeed():
    var special = true
    if not a0.getMaterial().isAlwaysDestroyable():
      special = self.inventory.getSelectedItem()[].canDestroySpecial(a0)
    let speed = self.getDestroySpeed(a0)
    let hardness = a0.getDestroySpeed()
    if not special:
      result = (speed / hardness) * 0.01'f32
    else:
      result = (speed / hardness) * 0.033333335'f32
  else:
    result = 0.0'f32

proc canDestroy(self: Player, a0: Block): bool {.impl: "player_canDestroy".} =
  if a0.getMaterial().isAlwaysDestroyable():
    true
  else:
    self.inventory.getSelectedItem()[].canDestroySpecial(a0)

proc getPermissions(self: Player): CommandPermissionLevel {.impl: "player_getPermissions".} =
  self.abilities.getCommandPermissions()

proc setPermissions(self: Player, level: CommandPermissionLevel) {.impl: "player_setPermissions".} =
  self.abilities.setCommandPermissions(level)

proc canUseCommandBlocks(self: Player): bool {.impl: "player_canUseCommandBlocks".} =
  if not self.abilities.getBool(abilityInstabuild):
    false
  else:
    int32(self.abilities.getCommandPermissions()) != 0

proc readAdditionalSaveData(self: Player, a0: CompoundTag) {.impl: "player_readAdditionalSaveData".} =
  Mob_readAdditionalSaveData(self, a0)
  if a0.contains("Inventory", TagType(9)):
    self.inventory.load(a0.getList("Inventory"))
    if a0.contains("SelectedInventorySlot") and a0.contains("SelectedContainerId"):
      let slot = a0.getInt("SelectedInventorySlot")
      let container = int8(a0.getInt("SelectedContainerId"))
      self.inventory.selectSlot(slot, ContainerID(int32(container)))
  var haveBed = false
  if a0.contains("Sleeping"):
    if a0.contains("SleepTimer"):
      if a0.contains("BedPositionX"):
        if a0.contains("BedPositionY"):
          haveBed = a0.contains("BedPositionZ")
  var stopSleeping = true
  if not haveBed:
    self.sleeping = false
    self.bedPos = BlockPos(x: 0, y: 0, z: 0)
  else:
    self.sleeping = a0.getBoolean("Sleeping")
    self.sleepTimer = a0.getShort("SleepTimer")
    let bedX = a0.getInt("BedPositionX")
    let bedY = a0.getInt("BedPositionY")
    let bedZ = a0.getInt("BedPositionZ")
    self.bedPos = BlockPos(x: bedX, y: bedY, z: bedZ)
    if self.sleeping:
      stopSleeping = false
  if stopSleeping:
    self.stopSleepInBed(true, true)
    let flags = DataItemInt8(self.entityData.get(0x1b))
    let old = flags.data
    flags.data = old and not 2'i8
    if (old and 2) != 0:
      self.entityData.markDirty(self.entityData.get(0x1b))
  else:
    self.sleeping = false
    let flags = DataItemInt8(self.entityData.get(0x1b))
    let old = flags.data
    flags.data = old or 2
    if (old and 2) == 0:
      self.entityData.markDirty(self.entityData.get(0x1b))
  self.entityData.setPosItem(0x1d, self.bedPos)
  var haveSpawn = false
  if a0.contains("SpawnX"):
    if a0.contains("SpawnY"):
      haveSpawn = a0.contains("SpawnZ")
  if haveSpawn:
    let spawnX = a0.getInt("SpawnX")
    let spawnY = a0.getInt("SpawnY")
    let spawnZ = a0.getInt("SpawnZ")
    self.respawnPosition = BlockPos(x: spawnX, y: spawnY, z: spawnZ)
    self.forcedRespawn = a0.getBoolean("SpawnForced")
  var haveLevel = false
  if a0.contains("PlayerLevel"):
    haveLevel = a0.contains("PlayerLevelProgress")
  if haveLevel:
    self.getMutableAttribute(Player.level).setDefaultValue(float32(a0.getInt("PlayerLevel")), 2)
    self.getMutableAttribute(Player.EXPERIENCE).setDefaultValue(a0.getFloat("PlayerLevelProgress"), 2)
    self.getMutableAttribute(Player.level).setDefaultValue(0.0'f32, 0)
    self.getMutableAttribute(Player.EXPERIENCE).setDefaultValue(0.0'f32, 0)
    self.unk11bc = true
    discard self.getXpNeededForNextLevel()
  self.abilities.loadSaveData(a0)
  if a0.contains("RideID"):
    self.savedRideId = EntityUniqueID(id: a0.getInt64("RideID"))
  if a0.contains("EnchantmentSeed"):
    self.enchantmentSeed = a0.getInt("EnchantmentSeed")
  if a0.contains("DimensionId"):
    let dimension = uint32(a0.getInt("DimensionId"))
    if dimension < 3:
      self.dimensionId = DimensionId(int32(dimension))
  if a0.contains("EnderChestInventory", TagType(9)):
    self.enderChestInventory.load(a0.getList("EnderChestInventory"))
  if a0.contains("MapIndex"):
    self.mapIndex = a0.getInt("MapIndex")
  var mode: GameType
  if not a0.contains("PlayerGameMode"):
    self.gameType = self.getLevel().getLevelData().getGameType()
    mode = self.gameType
  else:
    self.gameType = GameType(a0.getInt("PlayerGameMode"))
    mode = self.gameType
  self.setPlayerGameType(mode)
  if a0.contains("AgentID"):
    self.agentId = EntityUniqueID(id: a0.getInt64("AgentID"))

proc getXpNeededForNextLevel(self: Player): int32 {.impl: "player_getXpNeededForNextLevel".} =
  if not self.unk11bc:
    return self.unk11c0
  let lvl = ftoi(self.getAttribute(Player.level).getCurrentValue())
  let band = lvl div 0xf
  var needed: int32
  if band == 1:
    needed = lvl *% 5 -% 0x26
  elif band == 0:
    needed = lvl *% 2 +% 7
  else:
    needed = lvl *% 9 -% 0x9e
  self.unk11bc = false
  self.unk11c0 = needed
  needed

proc addAdditionalSaveData(self: Player, a0: CompoundTag) {.impl: "player_addAdditionalSaveData".} =
  Mob_addAdditionalSaveData(self, a0)
  a0.put("Offhand", self.saveOffhand())
  a0.put("Inventory", self.inventory.save())
  let selected = self.inventory.getSelectedSlot()
  a0.putInt("SelectedInventorySlot", selected.slot)
  a0.putInt("SelectedContainerId", int32(int8(int32(selected.containerId))))
  a0.putBoolean("Sleeping", self.isSleeping())
  a0.putShort("SleepTimer", self.sleepTimer)
  a0.putInt("BedPositionX", self.bedPos.x)
  a0.putInt("BedPositionY", self.bedPos.y)
  a0.putInt("BedPositionZ", self.bedPos.z)
  a0.putInt("SpawnX", self.respawnPosition.x)
  a0.putInt("SpawnY", self.respawnPosition.y)
  a0.putInt("SpawnZ", self.respawnPosition.z)
  a0.putBoolean("SpawnForced", self.forcedRespawn)
  a0.putInt("EnchantmentSeed", self.enchantmentSeed)
  if self.isRiding():
    a0.putInt64("RideID", self.ride.getUniqueID().id)
  a0.putInt("PlayerGameMode", int32(self.gameType))
  a0.putInt("PlayerLevel", ftoi(self.getAttribute(Player.level).getCurrentValue()))
  a0.putFloat("PlayerLevelProgress", self.getAttribute(Player.EXPERIENCE).getCurrentValue())
  a0.putInt("DimensionId", int32(self.respawnDimensionId))
  a0.put("EnderChestInventory", self.enderChestInventory.save())
  a0.putInt("MapIndex", self.mapIndex)
  if self.agentId.id != -1:
    a0.putInt64("AgentID", self.agentId.id)
  self.abilities.addSaveData(a0)

proc getPlayerLevel(self: Player): int32 {.impl: "player_getPlayerLevel".} =
  ftoi(self.getAttribute(Player.level).getCurrentValue())

proc getLevelProgress(self: Player): float32 {.impl: "player_getLevelProgress".} =
  self.getAttribute(Player.EXPERIENCE).getCurrentValue()

proc startCrafting(self: Player, pos: BlockPos, a1: bool) {.impl: "player_startCrafting".} =
  discard

proc startStonecutting(self: Player, pos: BlockPos) {.impl: "player_startStonecutting".} =
  discard

proc openFurnace(self: Player, pos: BlockPos) {.impl: "player_openFurnace".} =
  discard

proc openBrewingStand(self: Player, pos: BlockPos) {.impl: "player_openBrewingStand".} =
  discard

proc openHopper(self: Player, pos: BlockPos) {.impl: "player_openHopper".} =
  discard

proc openHopper(self: Player, id: EntityUniqueID) {.impl: "player_openHopperV2".} =
  discard

proc openDispenser(self: Player, pos: BlockPos, a1: bool) {.impl: "player_openDispenser".} =
  discard

proc openPortfolio(self: Player) {.impl: "player_openPortfolio".} =
  discard

proc openCommandBlock(self: Player, pos: BlockPos) {.impl: "player_openCommandBlock".} =
  discard

proc openCommandBlockMinecart(self: Player, id: EntityUniqueID) {.impl: "player_openCommandBlockMinecart".} =
  discard

proc openHorseInventory(self: Player, id: EntityUniqueID) {.impl: "player_openHorseInventory".} =
  discard

proc openNpcInteractScreen(self: Player, entity: Entity) {.impl: "player_openNpcInteractScreen".} =
  discard

proc openInventory(self: Player) {.impl: "player_openInventory".} =
  discard

proc openChalkboard(self: Player, chalkboard: ChalkboardBlockEntity) {.impl: "player_openChalkboard".} =
  discard

proc openTrading(self: Player, id: EntityUniqueID) {.impl: "player_openTrading".} =
  discard

proc openEnchanter(self: Player, pos: BlockPos) {.impl: "player_openEnchanter".} =
  discard

proc openBeacon(self: Player, pos: BlockPos) {.impl: "player_openBeacon".} =
  discard

proc openStructureEditor(self: Player, pos: BlockPos) {.impl: "player_openStructureEditor".} =
  discard

proc canOpenContainerScreen(self: Player): bool {.impl: "player_canOpenContainerScreen".} =
  self.containerManager == nil

proc take(self: Player, entity: Entity, count: int32) {.impl: "player_take".} =
  let packet = TakeItemEntityPacket(unk4: 2, unk8: 1, itemId: entity.getRuntimeID(), playerId: self.getRuntimeID())
  self.ownedRegion.getDimension2().sendBroadcast(packet, nil)

proc getHeadHeight(self: Player): float32 {.impl: "player_getHeadHeight".} =
  if self.isGliding():
    -1.1'f32
  else:
    0.12'f32

proc getCameraOffset(self: Player): float32 {.impl: "player_getCameraOffset".} =
  if self.isGliding():
    -1.1'f32
  else:
    0.0'f32

proc getRidingHeight(self: Player): float32 {.impl: "player_getRidingHeight".} =
  self.heightOffset + -0.4'f32

proc isHurt(self: Player): bool {.impl: "player_isHurt".} =
  if self.getHealth() < 1:
    false
  else:
    self.getHealth() < self.getMaxHealth()

proc isHungry(self: Player): bool {.impl: "player_isHungry".} =
  let instance = self.getAttribute(Player.HUNGER)
  not (instance.getCurrentValue() >= instance.getDefaultValue(2))

proc hurtImpl(self: Player, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "player_hurtImpl".} =
  self.noActionTime = 0
  if self.getHealth() < 1:
    return false
  if self.isSleeping():
    if not self.getLevel().isClientSide():
      if int32(source.getCause()) == 4:
        return false
      self.stopSleepInBed(true, true)
  var adjusted = damage
  var reachedCheck = false
  if source.isEntitySource():
    let attacker = source.getEntity()
    self.unk11a8 = attacker.getEntityTypeId()
    if attacker.hasCategory(EntityCategory(2)) and not attacker.hasCategory(EntityCategory(1)):
      if int32(source.getCause()) == 3 and EntityClassTree.isInstanceOf(source.getDamagingEntity(), EntityType(0x400050)):
        reachedCheck = true
      else:
        let settings = self.getLevel().getAdventureSettings()
        if damage == 0:
          return false
        if settings.noMvP:
          return false
    else:
      reachedCheck = true
  else:
    reachedCheck = true
  if reachedCheck and damage == 0:
    return false
  let helmet = self.getArmor(ArmorSlot(0))
  if helmet[].valid and helmet[].item != nil and not helmet[].isNull() and
      (int32(source.getCause()) == 0x11 or int32(source.getCause()) == 0x13):
    var copy = initItemInstance(self.getArmor(ArmorSlot(0))[])
    let roll = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10)
    copy.hurtAndBreak(ftoi((roll + roll) * float32(damage) + float32(damage * 4)), self)
    self.setArmor(ArmorSlot(0), copy)
    adjusted = ftoi(float32(damage) * 0.75'f32)
  if int32(source.getCause()) == 0x15:
    self.setStatusFlag(EntityFlags(0x1e), false)
    self.setSize(self.description.collisionBox.width, self.description.collisionBox.height)
  Mob_hurtImpl(self, source, adjusted, knock, ignite)

proc interact(self: Player, entity: Entity): bool {.impl: "player_interact".} =
  var interaction = initEntityInteraction(false)
  if entity.getInteraction(self, interaction):
    interaction.interact()
    result = true
    if entity.hasCategory(EntityCategory(2)):
      entity.setPersistent()
    return
  var held = initItemInstance(self.inventory.getSelectedItem()[])
  if not held.valid or held.item == nil:
    result = false
  elif held.isNull():
    result = false
  elif not entity.hasCategory(EntityCategory(2)):
    result = false
  elif not held.interactEnemy(Mob(entity), self):
    result = false
  else:
    if held.valid and held.item != nil and not held.isNull():
      result = true
      self.inventory.setSelectedItem(held)
    else:
      let slot = self.inventory.getSelectedSlot()
      self.inventory.clearSlot(slot.slot, slot.containerId)
      result = true

proc attack(self: Player, a0: Entity) {.impl: "player_attack".} =
  let attackBase = ftoi(self.getMutableAttribute(SharedAttributes.ATTACK_DAMAGE).getCurrentValue())
  let itemDamage = self.inventory.getSelectedItem()[].getAttackDamage()
  var damage: int32 = 2
  if itemDamage + attackBase != 1:
    damage = itemDamage + attackBase
  if self.hasEffect(MobEffect.DAMAGE_BOOST):
    let amplifier = self.getEffect(MobEffect.DAMAGE_BOOST)[].getAmplifier()
    if -1 < amplifier:
      var rounds = amplifier + 1
      while true:
        damage = ftoi(float32(damage) * 1.3'f32 + 1.0'f32)
        dec rounds
        if rounds == 0:
          break
  var dealt = damage
  if self.hasEffect(MobEffect.WEAKNESS):
    let amplifier = self.getEffect(MobEffect.WEAKNESS)[].getAmplifier()
    if -1 < amplifier:
      var step = -1
      while true:
        damage = ftoi(float32(damage) * 0.8'f32 + -0.5'f32)
        dealt = 0
        if damage < 0:
          break
        inc step
        dealt = damage
        if not (step < amplifier):
          break
  var living: Entity = nil
  if a0.hasCategory(EntityCategory(2)):
    dealt = dealt + EnchantUtils.getMeleeDamageBonus(Mob(a0), self)
    EnchantUtils.doPostDamageEffects(Mob(a0), self)
    living = a0
  let knockbackBonus = self.getMeleeKnockbackBonus()
  let sprinting = int32(self.isSprinting())
  if 0 < dealt:
    var critical = false
    if not (self.fallDistance <= 0.0'f32):
      if not self.onGround:
        if not self.onLadder(true):
          if not self.isInWater():
            if not self.hasEffect(MobEffect.BLINDNESS):
              if self.ride == nil:
                if a0.hasCategory(EntityCategory(2)):
                  dealt = ftoi(float32(dealt) * 1.5'f32)
                  critical = true
    var held = initItemInstance(self.inventory.getSelectedItem()[])
    let source = newEntityDamageByEntitySource(self, EntityDamageCause(2))
    let hurtOk = a0.hurt(source, dealt, true, false)
    if living != nil and hurtOk:
      self.setLastHurtMob(living)
      self.causeFoodExhaustion(FoodConstants.EXHAUSTION_ATTACK)
      if 0 < sprinting + knockbackBonus:
        let resistance = Mob(living).getAttribute(SharedAttributes.KNOCKBACK_RESISTANCE).getCurrentValue()
        if not (resistance >= 1.0'f32):
          let angle = self.rot.y * 0.0055555557'f32 * Math.PI * Math.mSinScale
          let amount = float32(sprinting + knockbackBonus)
          let push = Vec3(x: -0.5'f32 * amount * Math.mSin[ftoi(angle) and 0xffff],
                          y: 0.1'f32,
                          z: amount * 0.5'f32 * Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff])
          a0.push(push)
        self.velocity.x = self.velocity.x * 0.6'f32
        self.velocity.z = 0.6'f32 * self.velocity.z
        self.setSprinting(false)
      if a0.hasCategory(EntityCategory(1)):
        if not a0.getLevel().isClientSide() and a0.hurtMarked:
          a0.sendMotionToServer(true)
      if critical:
        self.crit(a0)
      if held.valid and held.item != nil and not held.isNull() and
          a0.hasCategory(EntityCategory(2)) and not self.isCreative():
        held.hurtEnemy(Mob(a0), self)
        self.inventory.setSelectedItem(held)
    else:
      self.playSynchronizedSound(LevelSoundEvent(0x28), a0.getAttachPos(EntityLocation(1)), -1, false)
    if 0x11 < dealt:
      MinecraftEventing.fireEventAwardAchievement(self, MinecraftEventingAchievementIds(0x1e))
      achievementsGrant(self, achOverkill)

proc getAttackDamage(self: Player): int32 {.impl: "player_getAttackDamage".} =
  self.inventory.getSelectedItem()[].getAttackDamage()

proc recheckSpawnPosition(self: Player) {.impl: "player_recheckSpawnPosition".} =
  var pos = Vec3(x: 0, y: 0, z: 0)
  if int32(self.getDimensionId()) != int32(self.respawnDimensionId):
    return
  if not self.hasTeleportDestination and (not self.unk1131 or not self.isAlive() or self.unkf98 == 4):
    if not self.isAlive() or self.unkf98 == 4:
      var spawn = self.respawnPosition
      if spawn.y < 0:
        spawn = self.getLevel().getSharedSpawnPos()
      pos = initVec3(spawn)
    else:
      pos = Vec3(x: self.pos.x, y: self.aabb.min.y, z: self.pos.z)
    if self.spawnChunkSource.getAvailableChunk(initChunkPos(pos)) == nil:
      if self.spawnChunkSource == nil:
        return
      self.spawnChunkSource.centerAt(pos, 16.0'f32)
      return
    if not self.isAlive() and not self.forcedRespawn and -1 < self.respawnPosition.y:
      let own = self.respawnPosition
      let shared = self.getLevel().getSharedSpawnPos()
      if (own.x != shared.x or own.y != shared.y or own.z != shared.z) and not self.checkBed(true):
        self.bedPos = initBlockPos(Vec3.ZERO)
        self.respawnPosition = self.getLevel().getSharedSpawnPos()
        self.unk1129 = true
        return
  else:
    pos = self.getPos()
  let region = newBlockSource(self.getLevel(), self.getDimension(), self.spawnChunkSource, true, false)
  if float32(int32(self.getDimension().height)) <= pos.y:
    pos.y = float32(region.getAboveTopSolidBlock(truncToInt32(pos.x), truncToInt32(pos.z), true, true))
  if self.unk112a:
    self.unk112a = false
    pos.x = pos.x + 5.0'f32
    pos.y = float32(region.getAboveTopSolidBlock(truncToInt32(pos.x), truncToInt32(pos.z), true, true))
  var blockPos = initBlockPos(pos)
  if int32(self.gameType) != 2 and not self.abilities.isFlying():
    if self.getDimension().isNaturalDimension():
      if not self.unk1131:
        discard self.fixStartSpawnPosition(blockPos, @[region, self.ownedRegion])
        discard self.fixSpawnPosition(blockPos, @[region, self.ownedRegion])
        pos = initVec3(blockPos)
        self.ensureSafeSpawnPosition(pos)
      elif self.fixSpawnPosition(blockPos, @[region, self.ownedRegion]) == 0:
        pos = initVec3(self.getLevel().getSharedSpawnPos())
        pos.y = float32(region.getAboveTopSolidBlock(truncToInt32(pos.x), truncToInt32(pos.z), true, true))
        self.unk1129 = true
      else:
        pos = initVec3(blockPos)
        self.ensureSafeSpawnPosition(pos)
  self.teleportDestination = Vec3(x: pos.x, y: pos.y + cast[float32](0x3fcf5c2a'u32), z: pos.z)
  self.hasTeleportDestination = true
  self.packetSender.send(self.clientId, RespawnPacket(unk4: 2, unk8: 1, pos: self.teleportDestination))
  region.destruct()

proc hasRespawnPosition(self: Player): bool {.impl: "player_hasRespawnPosition".} =
  self.respawnPosition.y >= 0

proc getSpawnPosition(self: Player): BlockPos {.impl: "player_getSpawnPosition".} =
  self.respawnPosition

proc isForcedRespawn(self: Player): bool {.impl: "player_isForcedRespawn".} =
  self.forcedRespawn

proc fixSpawnPosition(self: Player, pos: var BlockPos, regions: seq[BlockSource]): int32 {.impl: "player_fixSpawnPosition".} =
  var box = self.aabb
  box.move(float32(pos.x) - self.aabb.min.x,
                   (cast[float32](0x34000000'u32) - self.aabb.min.y) + float32(pos.y -% 1),
                   float32(pos.z) - self.aabb.min.z)
  var blocked = false
  for region in regions:
    if not region.hasChunksAt(box):
      continue
    var probe = BlockPos(x: pos.x, y: pos.y +% 2, z: pos.z)
    var lava = blocked
    if probe.y >= 0:
      while true:
        let material = region.getMaterial(probe)
        if material.isType(MaterialType(6)):
          lava = true
          break
        if material.isSolidBlocking():
          break
        let y = probe.y
        probe.y = y -% 1
        if y <= 0:
          break
    blocked = lava
    if float32(int32(self.getDimension().height)) >= box.min.y:
      while true:
        let liquid = region.containsLiquid(box, MaterialType(6))
        let under = BlockPos(x: pos.x, y: truncToInt32(box.min.y), z: pos.z)
        var done = false
        if region.isSolidBlockingBlock(under):
          blocked = false
        else:
          blocked = blocked or liquid
          let boxes = region.fetchAABBs(box, false)
          if not (boxes[].len != 0 or blocked or liquid):
            done = true
        if done:
          pos.y = truncToInt32(box.min.y)
          return 1
        box.move(0.0'f32, 1.0'f32, 0.0'f32)
        if not (float32(int32(self.getDimension().height)) >= box.min.y):
          break
    var distance = 4'i32
    while distance <= 0x10:
      var best = 6'i32
      var saved = pos
      var side = 3'i32
      while true:
        let dir = Facing.dIRECTION[side - 1]
        var candidate = BlockPos(x: dir.x *% distance +% pos.x, y: dir.y *% distance +% pos.y,
                                 z: dir.z *% distance +% pos.z)
        candidate = region.getHeightmapPos(candidate)
        let material = region.getMaterial(candidate)
        if material.isType(MaterialType(5)):
          best = side - 1
          saved = candidate
        elif not material.isType(MaterialType(6)):
          pos = candidate
          return 1
        if side > 5:
          break
        inc side
      if best != 6:
        pos = saved
        return 1
      distance += 4
  0

proc ensureSafeSpawnPosition(self: Player, pos: var Vec3) {.impl: "player_ensureSafeSpawnPosition".} =
  let half = 0.5'f32
  let fracZ = abs(pos.z) - float32(ftoi(abs(pos.z)))
  let halfDepth = abs((self.aabb.max.z - self.aabb.min.z) * half)
  if halfDepth <= fracZ:
    let fracX = abs(pos.x) - float32(ftoi(abs(pos.x)))
    let halfWidth = abs((self.aabb.max.x - self.aabb.min.x) * half)
    if halfWidth <= fracX and not (fracX > 1.0'f32 - halfWidth) and not (fracZ > 1.0'f32 - halfDepth):
      return
  let snapped = initVec3(initBlockPos(pos))
  pos.y = snapped.y
  pos.x = snapped.x + half
  pos.z = half + snapped.z

proc fixStartSpawnPosition(self: Player, pos: var BlockPos, regions: seq[BlockSource]): bool {.impl: "player_fixStartSpawnPosition".} =
  var box = self.aabb
  box.move(float32(pos.x) - self.aabb.min.x,
                   (cast[float32](0x34000000'u32) - self.aabb.min.y) + float32(pos.y -% 1),
                   float32(pos.z) - self.aabb.min.z)
  let original = pos
  const offsets = [BlockPos(x: 8, y: 0, z: 0), BlockPos(x: -8, y: 0, z: 0),
                   BlockPos(x: 0, y: 0, z: 8), BlockPos(x: 0, y: 0, z: -8)]
  var index = 0'i32
  for region in regions:
    if not region.hasChunksAt(box):
      return original.x != pos.x or original.y != pos.y or original.z != pos.z
    var tries = 0x10'i32
    var moved = false
    while true:
      let previous = moved
      var probe = BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)
      var liquid = false
      moved = previous
      if pos.y > 0:
        while true:
          let material = region.getMaterial(probe)
          if material.isType(MaterialType(6)) or material.isType(MaterialType(5)):
            liquid = true
            break
          if material.isSolidBlocking():
            moved = false
            break
          let y = probe.y
          probe.y = y -% 1
          if y <= 0:
            break
      if liquid:
        pos.x = pos.x +% offsets[index].x
        pos.z = pos.z +% offsets[index].z
        if region.getChunkAt(pos) == nil:
          inc index
          pos = original
          tries = 0x10
        else:
          pos.y = region.getAboveTopSolidBlock(pos.x, pos.z, true, true)
        moved = true
      if not moved or tries < 2:
        break
      dec tries
      if index >= 4:
        pos = original
        return false
    if index > 3:
      break
    if not moved:
      return original.x != pos.x or original.y != pos.y or original.z != pos.z
  pos = original
  false

proc setTeleportDestination(self: Player, pos: Vec3) {.impl: "player_setTeleportDestination".} =
  self.teleportDestination = pos
  self.hasTeleportDestination = true

proc sendMotionPacketIfNeeded(self: Player) {.impl: "player_sendMotionPacketIfNeeded".} =
  discard

proc onMovePlayerPacketNormal(self: Player, pos: Vec3, rot: Vec2) {.impl: "player_onMovePlayerPacketNormal".} =
  if not self.getRegion().hasBlock(initBlockPos(pos)):
    self.setPos(pos)
    self.setRot(rot)
  else:
    self.lerpTo(pos, rot, 3)

proc handleMovePlayerPacket(self: Player, mode: PlayerPositionMode, pos: Vec3, rot: Vec2, yHeadRot: float32, a4: int32, a5: int32) {.impl: "player_handleMovePlayerPacket".} =
  self.positionMode = mode
  case int32(mode)
  of 0:
    self.onMovePlayerPacketNormal(pos, rot)
  of 1:
    self.setPos(pos)
    self.setRot(rot)
    self.resetPos(false)
  of 2:
    self.setRot(rot)
    self.teleportTo(pos, a4, a5)
  of 3:
    self.rot.x = rot.x
  else:
    discard
  self.yHeadRot = yHeadRot

proc respawn(self: Player) {.impl: "player_respawn".} =
  if not self.unkf28:
    if not self.getLevel().isClientSide():
      if self.getHealth() < 1:
        ExperienceOrb.spawnOrbs(self.getRegion(), self.getPos(), self.getExperienceReward(), ExperienceOrbDropType(3), nil)
        self.unkf28 = true
  self.reset()
  self.resetPos(self.getHealth() < 1)
  if self.getHealth() > 0:
    self.deathTime = 0
    self.unkf16 = false
  self.setPos(self.teleportDestination)
  self.posOld = self.teleportDestination
  if self.unk1131:
    if self.getLevel().isClientSide():
      self.packetSender.send(PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), face: -1,
                                                action: 7, runtimeId: self.getRuntimeID()))
  if not self.getLevel().isClientSide():
    self.packetSender.send(self.clientId, SetHealthPacket(unk4: 2, unk8: 1, health: self.getHealth()))
  self.hasTeleportDestination = false
  self.unk1129 = false
  self.unkf28 = false

proc dropEquipment(self: Player, a0: EntityDamageSource, a1: int32) {.impl: "player_dropEquipment".} =
  Mob_dropEquipment(self, a0, a1)
  self.sendInventory()

proc getCarriedItem(self: Player): ptr ItemInstance {.impl: "player_getCarriedItem".} =
  self.inventory.getSelectedItem()

proc setCarriedItem(self: Player, a0: ItemInstance) {.impl: "player_setCarriedItem".} =
  self.inventory.setSelectedItem(a0)

proc remove(self: Player) {.impl: "player_remove".} =
  self.setInvisible(true)
  Entity_remove(self)

proc isHiddenFrom(self: Player, mob: Mob): bool {.impl: "player_isHiddenFrom".} =
  let kind = mob.getEntityTypeId()
  if kind != 0xb21 and kind != 0x30b20 and kind != 0x110b30 and kind != 0x110b22:
    return false
  let helmet = self.getArmor(ArmorSlot(0))
  var worn: Item = nil
  if helmet[].valid and helmet[].item != nil and not helmet[].isNull():
    worn = helmet[].item
  if worn != Item.mSkull:
    return false
  let aux = int16(helmet[].getAuxValue())
  if kind == 0xb21 and aux == 4:
    return true
  if kind == 0x110b22 and aux == 0:
    return true
  if kind == 0x110b30 and aux == 1:
    return true
  kind == 0x30b20 and aux == 2

proc setSpeed(self: Player, a0: float32) {.impl: "player_setSpeed".} =
  self.speed = a0

proc hasResource(self: Player, id: int32): bool {.impl: "player_hasResource".} =
  self.inventory.hasResource(id)

proc setRespawnDimensionId(self: Player, dimension: DimensionId) {.impl: "player_setRespawnDimensionId".} =
  self.respawnDimensionId = dimension

proc crackBlock(self: Player, pos: BlockPos, face: int8) {.impl: "player_crackBlock".} =
  self.packetSender.send(PlayerActionPacket(unk4: 2, unk8: 1, pos: pos, face: int32(face), action: 0x12,
                                            runtimeId: self.getRuntimeID()))

proc openContainer(self: Player, pos: BlockPos) {.impl: "player_openContainer".} =
  discard

proc openContainer(self: Player, id: EntityUniqueID) {.impl: "player_openContainerV2".} =
  discard

proc openAnvil(self: Player, pos: BlockPos) {.impl: "player_openAnvil".} =
  discard

proc canUseCarriedItemWhileMoving(self: Player): bool {.impl: "player_canUseCarriedItemWhileMoving".} =
  var held = self.inventory.getSelectedItem()[]
  if self.unkfac:
    held = ItemInstance.EMPTY_ITEM
  if not held.valid or held.item == nil or held.isNull():
    false
  elif held.item == Item.mBow:
    true
  else:
    held.item.foodComponent != nil

proc handleEntityEvent(self: Player, a0: EntityEvent, a1: int32) {.impl: "player_handleEntityEvent".} =
  if int32(a0) != 0x41:
    if int32(a0) == 0x22:
      discard self.addLevelsBody(a1)
    elif int32(a0) == 9:
      self.completeUsingItem()
    else:
      Mob_handleEntityEvent(self, a0, a1)

proc addLevelsImpl(self: Player, levels: int32): int32 {.impl: "player_addLevelsImpl".} =
  self.addLevelsBody(levels)

proc sendInventory(self: Player) {.impl: "player_sendInventory".} =
  let copies = self.inventory.getSlotCopies(ContainerID(0))
  let main = ContainerSetContentPacket(unk4: 2, unk8: 1, containerId: 0, targetId: self.getUniqueID())
  var i = 9
  while i < copies.len:
    main.items.add(initItemInstance(copies[i]))
    inc i
  var slot = 0'i32
  while slot < self.inventory.getLinkedSlotsCount():
    main.hotbar.add(self.inventory.getLinkedSlot(slot))
    inc slot
  self.packetSender.send(self.clientId, main)
  let armor = ContainerSetContentPacket(unk4: 2, unk8: 1, containerId: 0x78, targetId: self.getUniqueID())
  for piece in self.armor:
    armor.items.add(initItemInstance(piece))
  self.packetSender.send(self.clientId, armor)
  let offhand = ContainerSetContentPacket(unk4: 2, unk8: 1, containerId: 0x77, targetId: self.getUniqueID())
  offhand.items.add(if self.hand[1].valid: initItemInstance(self.hand[1]) else: initItemInstance())
  self.packetSender.send(self.clientId, offhand)
  let selected = self.inventory.getSelectedSlot()
  self.packetSender.send(self.clientId, ContainerSetSlotPacket(unk4: 2, unk8: 1,
    containerId: cast[uint8](int8(int32(selected.containerId))), slot: 0, hotbarSlot: selected.slot,
    item: initItemInstance(), selectSlot: 1))

proc sendInventorySlot(self: Player, slot: int32) {.impl: "player_sendInventorySlot".} =
  if -1 < slot and slot < self.inventory.getLinkedSlotsCount():
    let item = self.inventory.getItem(self.inventory.getLinkedSlot(slot), ContainerID(0))
    let packet = ContainerSetSlotPacket(unk4: 2, unk8: 1, containerId: 0, slot: slot, hotbarSlot: 0,
                                        item: initItemInstance(item), selectSlot: 0)
    self.packetSender.send(self.clientId, packet)

proc getSelectedItemSlot(self: Player): int32 {.impl: "player_getSelectedItemSlot".} =
  self.inventory.getLinkedSlot(self.inventory.getSelectedSlot().slot)

proc openSign(self: Player, pos: BlockPos) {.impl: "player_openSign".} =
  discard

proc isLocalPlayer(self: Player): bool {.impl: "player_isLocalPlayer".} =
  false

proc tickWorld(self: Player, tick: Tick): int32 {.impl: "player_tickWorld".} =
  if not self.unk10d0:
    return 0
  if not self.getLevel().isClientSide():
    for id in self.inventory.getAllContainerIds():
      for item in self.inventory.getComplexItems(id):
        let packet = ComplexItem(item.item).getUpdatePacket(item, self.getRegion().getLevel2(), self)
        if packet != nil:
          self.getDimension().sendBroadcast(packet, nil)
  let center = initChunkPos(self.pos)
  discard self.getLevel()
  var i = 0
  while i < Level.tickingChunksOffset.len:
    let offset = Level.tickingChunksOffset[i]
    let chunk = self.ownedRegion.getChunkSource().getExistingChunk(ChunkPos(x: offset.x +% center.x, z: offset.z +% center.z))
    if chunk != nil:
      let state = uint8(int32(chunk.getState()) and 0xff)
      if 1 < state:
        if state < 8:
          result += 1
        else:
          result += 2
          if not chunk.wasTickedThisTick(tick):
            if not self.getLevel().isClientSide() and self.getLevel().getTearingDown():
              chunk.tickBlockEntities(self.getRegion())
            else:
              chunk.tick(self, tick)
    inc i
  discard Entity(self).tick(self.getRegion())
  if not self.getLevel().isClientSide() and not self.hasTeleportDestination:
    if not (self.unk1131 and self.getHealth() > 0 and self.unkf98 != 4):
      self.recheckSpawnPosition()
  if self.unk1131 and self.savedRideId.id != -1:
    let ride = self.getLevel().fetchEntity(self.savedRideId, false)
    if ride != nil:
      if ride.canAddRider(self):
        if not (ride.distanceTo(self) >= 10.0'f32):
          discard self.startRiding(ride)
    self.savedRideId = EntityUniqueID(id: -1)

proc rideTick(self: Player) {.impl: "player_rideTick".} =
  let savedRot = self.rot
  MinecraftEventing.fireEventPlayerTransform(self)
  Mob_rideTick(self)
  self.bobOld = self.bob
  self.bob = 0
  if self.ride != nil:
    let cur = self.ride.getPos()
    let old = self.ride.getPosOld()
    self.checkMovementStats(Vec3(x: cur.x - old.x, y: cur.y - old.y, z: cur.z - old.z))
    if self.ride.getEntityTypeId() == 0x130c:
      self.rot = savedRot
      self.yBodyRot = Mob(self.ride).yBodyRot

proc getStandingPositionOnBlock(self: Player, pos: BlockPos): Vec3 {.impl: "player_getStandingPositionOnBlock".} =
  let offset = initBlockPos(Vec3(x: 0, y: self.heightOffset, z: 0))
  initVec3(BlockPos(x: pos.x + offset.x, y: pos.y + 2 + offset.y, z: pos.z + offset.z))

proc isPushable(self: Player): bool {.impl: "player_isPushable".} =
  false

proc isPushableByPiston(self: Player): bool {.impl: "player_isPushableByPiston".} =
  true

proc setChunkRadius(self: Player, radius: uint32) {.impl: "player_setChunkRadius".} =
  self.chunkRadius = int32(radius)
  if self.chunkSource != nil:
    self.chunkSource.setRadius(int32(radius shl 4))

proc updateTeleportDestPos(self: Player) {.impl: "player_updateTeleportDestPos".} =
  var spot = self.respawnPosition
  if spot.y < 0:
    spot = self.level.getSharedSpawnPos()
  self.teleportDestination = initVec3(spot)

proc setSkin(self: Player, name: string, data: seq[uint8]) {.impl: "player_setSkin".} =
  self.skin.updateSkin(name, data)
  self.unkf4 = 0x1e

proc getSkin(self: Player): SkinInfoData {.impl: "player_getSkin".} =
  self.skin

proc getPortalCooldown(self: Player): int32 {.impl: "player_getPortalCooldown".} =
  10

proc getPortalWaitTime(self: Player): int32 {.impl: "player_getPortalWaitTime".} =
  if self.abilities.getBool(abilityInvulnerable):
    0
  else:
    0x50

proc setPlayerGameType(self: Player, gameType: GameType) {.impl: "player_setPlayerGameType".} =
  let previous = int32(self.gameType)
  self.gameType = gameType
  if (uint32(int32(gameType)) - 3'u32) < 2'u32:
    if (uint32(previous) - 3'u32) > 1'u32:
      self.savedPos = self.getInterpolatedPosition(1.0'f32)
    self.abilities.setAbility(abilityFlying, true)
    self.abilities.setAbility(abilityMayfly, true)
    self.abilities.setAbility(abilityInstabuild, true)
    self.abilities.setAbility(abilityInvulnerable, true)
    self.abilities.setAbility(abilityNoclip, true)
    self.setInvisible(true)
  else:
    var invulnerable: bool
    if self.isCreative():
      if (uint32(previous) - 3'u32) < 2'u32:
        self.teleportDestination = self.savedPos
        self.hasTeleportDestination = true
        self.teleportTo(self.savedPos, 0, 1)
        discard self.getInterpolatedPosition(1.0'f32)
        self.abilities.setAbility(abilityFlying, false)
        self.setInvisible(false)
      self.abilities.setAbility(abilityMayfly, true)
      self.abilities.setAbility(abilityInstabuild, true)
      invulnerable = true
    else:
      if uint32(int32(self.gameType)) > 3'u32:
        return
      if ((0xd'u32 shr (uint32(int32(self.gameType)) and 0xf)) and 1) == 0:
        return
      if (uint32(previous) - 3'u32) < 2'u32:
        self.teleportDestination = self.savedPos
        self.hasTeleportDestination = true
        self.teleportTo(self.savedPos, 0, 1)
        discard self.getInterpolatedPosition(1.0'f32)
        self.setInvisible(false)
      self.abilities.setAbility(abilityFlying, false)
      self.abilities.setAbility(abilityMayfly, false)
      self.abilities.setAbility(abilityInstabuild, false)
      invulnerable = false
    self.abilities.setAbility(abilityInvulnerable, invulnerable)
    self.abilities.setAbility(abilityNoclip, false)

proc eat(self: Player, item: ItemInstance) {.impl: "player_eat".} =
  if item.valid and item.item != nil and not item.isNull():
    let food = item.item.foodComponent
    if zfEq(self.getAttribute(Player.HUNGER).getCurrentValue(), 0.0'f32) and Item.mRotten_flesh.id == item.item.id:
      MinecraftEventing.fireEventAwardAchievement(self, MinecraftEventingAchievementIds(0x14))
    self.eat(food[].getNutrition(), food[].getSaturationModifier())
    MinecraftEventing.fireEventItemUsed(self, item, MinecraftEventingUseMethod(1))

proc eat(self: Player, hunger: int32, saturation: float32) {.impl: "player_eatV2".} =
  let hungerAttr = self.getMutableAttribute(Player.HUNGER)
  let saturationAttr = self.getMutableAttribute(Player.SATURATION)
  let amount = float32(hunger)
  hungerAttr.addBuff(newInstantaneousAttributeBuff(amount, AttributeBuffType(8)))
  saturationAttr.setMaxValue(hungerAttr.getCurrentValue())
  saturationAttr.addBuff(newInstantaneousAttributeBuff((amount + amount) * saturation, AttributeBuffType(8)))

proc crit(self: Player, entity: Entity) {.impl: "player_crit".} =
  if not self.getLevel().isClientSide():
    self.packetSender.send(AnimatePacket(unk4: 2, unk8: 1, runtimeId: entity.getRuntimeID(), action: 4, data: 0))

proc getExperienceReward(self: Player): int32 {.impl: "player_getExperienceReward".} =
  let lvl = ftoi(self.getAttribute(Player.level).getCurrentValue())
  if lvl *% 7 < 101:
    lvl *% 7
  else:
    100

proc getEnchantmentSeed(self: Player): int32 {.impl: "player_getEnchantmentSeed".} =
  self.enchantmentSeed

proc spawnExperienceOrb(self: Player, pos: Vec3, amount: int32) {.impl: "player_spawnExperienceOrb".} =
  if self.getLevel().isClientSide():
    self.packetSender.send(SpawnExperienceOrbPacket(unk4: 2, unk8: 1, pos: pos, count: amount))

proc lavaHurt(self: Player) {.impl: "player_lavaHurt".} =
  Entity_lavaHurt(self)
  if self.hasEffect(MobEffect.FIRE_RESISTANCE):
    if not self.getLevel().isClientSide():
      let packet = newEventPacket(self, MinecraftEventingAchievementIds(0x27), true)
      self.sendEventPacket(packet)

proc isInvulnerableTo(self: Player, a0: EntityDamageSource): bool {.impl: "player_isInvulnerableTo".} =
  if self.abilities.getBool(abilityInvulnerable):
    return true
  let cause = uint32(int32(a0.getCause()))
  let attacker = a0.getEntity()
  template rules: untyped = self.level.getGameRules()
  if not rules.getBool(gameRuleDrowningDamage) and (cause == 4 or cause == 9):
    return true
  if not rules.getBool(gameRuleFireDamage) and (cause == 8 or (cause or 1) == 7):
    return true
  if not self.level.getGameRules().getBool(gameRuleFallDamage) and int32(a0.getCause()) == 5:
    return true
  let pvp = self.level.getGameRules().getBool(gameRulePvp)
  if attacker != nil and not pvp and attacker.hasType(EntityType(0x13f)):
    return true
  Entity_isInvulnerableTo(self, a0)

proc addExperience(self: Player, amount: int32) {.impl: "player_addExperience".} =
  let experience = self.getAttribute(Player.EXPERIENCE).getCurrentValue()
  var needed = self.getXpNeededForNextLevel()
  var progress = float32(amount) / float32(needed) + experience
  self.score = self.score +% amount
  while 1.0'f32 <= progress:
    let previousNeeded = float32(needed)
    virtualAddLevels(self, 1)
    needed = self.getXpNeededForNextLevel()
    progress = (previousNeeded * (progress + -1.0'f32)) / float32(needed)
  let instance = self.getMutableAttribute(Player.EXPERIENCE)
  instance.resetToMinValue()
  instance.addBuff(newInstantaneousAttributeBuff(progress, AttributeBuffType(8)))

proc addLevels(self: Player, levels: int32) {.impl: "player_addLevels".} =
  if self.getLevel().isClientSide():
    let packet = EntityEventPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), eventId: 0x22, data: levels)
    self.getLevel().getPacketSender().send(packet)
  discard self.addLevelsBody(levels)

proc getAddPacket(self: Player): Packet {.impl: "player_getAddPacket".} =
  newAddPlayerPacket(self)

proc isWorldBuilder(self: Player): bool {.impl: "player_isWorldBuilder".} =
  self.abilities.getBool(abilityWorldbuilder)

proc hasOpenContainer(self: Player): bool {.impl: "player_hasOpenContainer".} =
  self.containerManager != nil

proc getContainerManager(self: Player): IContainerManager {.impl: "player_getContainerManager".} =
  self.containerManager

proc getHudContainerManagerModel(self: Player): WeakRef[HudContainerManagerModel] {.impl: "player_getHudContainerManagerModel".} =
  self.inventory.getHudContainerManagerModel()

proc setEquippedSlot(self: Player, slot: ArmorSlot, id: int32, aux: int32) {.impl: "player_setEquippedSlot".} =
  self.setEquippedSlot(slot, initItemInstance(id, 1, aux))

proc setEquippedSlot(self: Player, slot: ArmorSlot, item: ItemInstance) {.impl: "player_setEquippedSlotV2".} =
  discard self.armor[int32(slot)].assign(item)

proc getEquippedTotem(self: Player): ptr ItemInstance {.impl: "player_getEquippedTotem".} =
  result = Mob(self).getOffhandSlot()
  if result[].isNull() or result.item != Item.mTotem:
    let selected = self.inventory.getSelectedItem()
    result = addr ItemInstance.EMPTY_ITEM
    if not selected[].isNull() and self.inventory.getSelectedItem().item == Item.mTotem:
      return self.inventory.getSelectedItem()

proc consumeTotem(self: Player): bool {.impl: "player_consumeTotem".} =
  Mob_consumeTotem(self)

proc getLuck(self: Player): float32 {.impl: "player_getLuck".} =
  self.getAttribute(SharedAttributes.LUCK).getCurrentValue()

proc getEventing(self: Player): MinecraftEventing {.impl: "player_getEventing".} =
  self.level.getEventing()

proc sendEventPacket(self: Player, packet: EventPacket) {.impl: "player_sendEventPacket".} =
  self.getLevelConst().getPacketSender().send(self.clientId, packet)

proc shouldUpdateBossGUIBinds(self: Player): bool {.impl: "player_shouldUpdateBossGUIBinds".} =
  self.updateBossGUIBinds

proc shouldUpdateBosGUIControls(self: Player): bool {.impl: "player_shouldUpdateBosGUIControls".} =
  self.updateBossGUIControls

proc startGliding(self: Player) {.impl: "player_startGliding".} =
  self.setStatusFlag(EntityFlags(0x1e), true)
  let side = self.description.collisionBox.width
  self.setSize(side, side)

proc onSuspension(self: Player) {.impl: "player_onSuspension".} =
  discard

proc setAgent(self: Player, agent: Agent) {.impl: "player_setAgent".} =
  if agent == nil:
    self.agentId = EntityUniqueID(id: -1)
  else:
    self.agentId = agent.getUniqueID()
    agent.setOwner(self.getUniqueID())

proc getAgent(self: Player): Agent {.impl: "player_getAgent".} =
  Agent(self.getLevelConst().getAutonomousEntity(self.agentId))

proc isChatAllowed(self: Player): bool {.impl: "player_isChatAllowed".} =
  if self.abilities.getBool(abilityMute):
    false
  elif not self.getLevel().getGameRules().getBool(gameRuleGlobalMute):
    true
  else:
    self.isTeacher()

proc canBePulledIntoVehicle(self: Player): bool {.impl: "player_canBePulledIntoVehicle".} =
  false

proc fireDimensionChangedEvent(self: Player, dimension: DimensionId) {.impl: "player_fireDimensionChangedEvent".} =
  if int32(dimension) != 2:
    let nearby = self.getRegion().getEntities(EntityType(0x100), self.aabb.grow(Vec3(x: 20.0'f32, y: 20.0'f32, z: 20.0'f32)), self)
    for mob in nearby[]:
      Mob(mob.get).onPlayerDimensionChanged(self, dimension)

proc getDirection(self: Player): int8 {.impl: "player_getDirection".} =
  let angle = Math.DEGRAD * self.rot.y * Math.mSinScale
  let sine = Math.mSin[ftoi(angle) and 0xffff]
  let cosine = -Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff]
  int8(Direction.getDirection(sine, cosine))

proc addListener(self: Player, listener: PlayerListener) {.impl: "player_addListener".} =
  self.listeners.add(unowned(listener))

proc removeListener(self: Player, listener: PlayerListener) {.impl: "player_removeListener".} =
  var i = 0
  while i < self.listeners.len:
    if self.listeners[i] == listener:
      self.listeners.delete(i)
      return
    inc i

proc startCooldown(self: Player, item: Item) {.impl: "player_startCooldown".} =
  if item != nil:
    let kind = item.getCooldownType()
    if int32(kind) != -1:
      let time = item.getCooldownTime()
      self.cooldowns[int32(item.getCooldownType())] = time

proc getItemCooldownLeft(self: Player, kind: CooldownType): int32 {.impl: "player_getItemCooldownLeft".} =
  if int32(kind) == -1:
    return 0
  self.cooldowns[int32(kind)]

proc isItemInCooldown(self: Player, kind: CooldownType): bool {.impl: "player_isItemInCooldown".} =
  self.getItemCooldownLeft(kind) > 0

proc canExistWhenDisallowMob(self: Player): bool {.impl: "player_canExistWhenDisallowMob".} =
  true

proc getMapIndex(self: Player): int32 {.impl: "player_getMapIndex".} =
  self.mapIndex

proc setMapIndex(self: Player, index: int32) {.impl: "player_setMapIndex".} =
  self.mapIndex = index

proc getFormattedNameTag(self: Player): string {.impl: "player_getFormattedNameTag".} =
  Entity_getFormattedNameTag(self)

proc chorusFruitTeleport(self: Player) {.impl: "player_chorusFruitTeleport".} =
  discard

proc getInteractText(self: Player): string {.impl: "player_getInteractText".} =
  I18n.get(self.entityData.getString(0x28))

proc getSkinAdjustments(self: Player): ptr SkinAdjustments {.impl: "player_getSkinAdjustments".} =
  addr self.skinAdjustments
