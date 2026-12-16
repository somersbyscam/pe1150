import gamemath
import api
import worldcorehelpers
import game/world/tickstats

template sendAll(self: Level, packet: Packet) =
  self.packetSender.send(packet)

template sendExcept(self: Level, exceptId: NetworkIdentifier, packet: Packet) =
  self.packetSender.sendBroadcast(exceptId, packet)

template sendEveryone(self: Level, packet: Packet) =
  self.packetSender.sendBroadcast(packet)

proc saveLess(a, b: LevelChunkQueuedSavingElement): bool = a.priority > b.priority

proc levelEventPacket(event: int32, pos: Vec3, data: int32): LevelEventPacket =
  LevelEventPacket(unk4: 2, unk8: 1, eventId: event, pos: pos, data: data)

proc soundPacket(sound: LevelSoundEvent, pos: Vec3, data: int32, entityType: EntityType, isBabyMob, isGlobal: bool): LevelSoundEventPacket =
  LevelSoundEventPacket(unk4: 2, unk8: 1, sound: cast[uint8](int32(sound) and 0xff), pos: pos, extraData: data,
    pitch: int32(entityType), unk24: isBabyMob, unk25: isGlobal)

proc persistLevelData(self: Level) =
  if not self.levelStorage.isNil:
    self.levelStorage.saveLevelData(self.levelData)
    if not self.levelStorage.isNil:
      for map in self.mapData.values:
        self.saveMapData(map)
    self.saveDimensionStructures()
  if not self.savedDataStorage.isNil:
    self.savedDataStorage.save()
proc getTradeTables(self: Level): ptr TradeTables {.impl: "level_getTradeTables".} =
  nil

proc createUniqueLevelID(T: typedesc[Level], seed: int32): string {.impl: "level_createUniqueLevelID".} =
  let epoch = cast[uint64](getEpochTimeS())
  let ms = cast[uint32](getTimeMs())
  var raw: array[2, uint32]
  raw[0] = uint32(epoch and 0xffffffff'u64) xor cast[uint32](seed)
  raw[1] = cast[uint32](ashr(seed, 31)) xor ms xor uint32(epoch shr 32)
  result = Util.base64_encode(cast[ptr uint8](addr raw[0]), 8'u32, true)
  for c in result.mitems:
    if c == '/':
      c = '-'

proc createRandomSeed(T: typedesc[Level]): uint32 {.impl: "level_createRandomSeed".} =
  if nbLevelRandomDeviceHook.isNil:
    stubHit("random_device")
  nbLevelRandomDeviceHook()

method onAppSuspended(self: LevelAppListener) {.raises: [].} =
  self.level.onAppSuspended()

proc construct(self: Level, soundPlayer: SoundPlayer, levelStorage: LevelStorage, levelName: string, settings: LevelSettings, isClientSide: bool, eventing: MinecraftEventing, resourcePackManager: ResourcePackManager, structureManager: var StructureManager) {.impl: "level_construct".} =
  let listener = LevelAppListener(level: self)
  construct(AppPlatformListener(listener), false)
  self.appPlatformListener = listener
  self.soundPlayer = soundPlayer
  self.unk40 = false
  self.unk41 = true
  self.lastUniqueID = -1
  self.lastRuntimeID = 0
  self.levelStorage = levelStorage
  self.savedDataStorage = newSavedDataStorage(levelStorage)
  self.levelData = newLevelData()
  self.entityDefinitions = newEntityDefinitionGroup(resourcePackManager, settings.shouldGenerateDocs())
  self.spawner = nil
  self.projectileFactory = nil
  self.behaviorFactory = newBehaviorFactory()
  new(self.behaviorTreeGroup)
  construct(self.behaviorTreeGroup[], resourcePackManager, self.behaviorFactory)
  self.portalForcer = newPortalForcer(self)
  self.hitResult = initHitResult()
  seedRandom(self.random, settings.getSeed())
  construct(self.animateRandom)
  self.netEventCallback = nil
  self.unk15f8 = false
  self.villages = newVillages(self)
  self.clientSide = isClientSide
  self.exporting = false
  self.lastSaveTime = 0.0
  self.lastTimeSyncTick = 0
  self.savingChunk = false
  self.taskGroup = newTaskGroup(WorkerPool.MAIN_THREAD[], "Level tasks")
  self.levelId = ""
  self.tearingDown = false
  self.eventing = eventing
  self.structureManager = addr structureManager
  self.unk16a4 = -1
  self.mobSpawnTick = 0
  self.finishedInitializing = false
  self.unk16d0 = nil
  new(self.spawner)
  construct(self.spawner[], self, self.entityDefinitions)
  EntityFactory.setDefinitionGroup(self.entityDefinitions)
  new(self.projectileFactory)
  construct(self.projectileFactory[], self)
  self.appPlatformListener.initListener(2.0'f32)
  if not self.savedDataStorage.load(self.villages, Villages.VILLAGE_FILE_ID):
    self.savedDataStorage.set(Villages.VILLAGE_FILE_ID, self.villages)
  AppPlatform.singleton().setSleepEnabled(false)
  if isClientSide or not self.levelStorage.loadLevelData(self.levelData):
    let generator = settings.getGenerator()
    let defaultSpawn = settings.getDefaultSpawn()
    let achievementsDisabled = settings.hasAchievementsDisabled()
    let edu = settings.isEduWorld()
    let rain = settings.getRainLevel()
    let lightning = settings.getLightningLevel()
    discard self.levelData.assign(newLevelData(settings, levelName, generator, defaultSpawn, achievementsDisabled, edu,
      rain, lightning))
  let spawn = self.levelData.getSpawn()
  if not isClientSide and (spawn.y == 0x100 or spawn.y == 0x80):
    let fixed = self.levelStorage.loadData("LevelSpawnWasFixed")
    if fixed.len == 0:
      self.levelData.setSpawn(BlockPos(x: spawn.x, y: 0x7fff, z: spawn.z))
      self.levelStorage.saveData("LevelSpawnWasFixed", "True")
  self.levelData.setForceGameType(settings.forceGameType())
  if self.levelData.getForceGameType():
    self.levelData.setGameType(settings.getGameType())
  if self.levelData.achievementsWillBeDisabledOnLoad():
    self.levelData.disableAchievements()
  if settings.shouldOverrideSavedSettings():
    settings.overrideSavedSettings(self.levelData)
  if not self.savedDataStorage.load(self.portalForcer, PortalForcer.PORTAL_FILE_ID):
    self.savedDataStorage.set(PortalForcer.PORTAL_FILE_ID, self.portalForcer)
  self.lastUniqueID = cast[int64](uint64(cast[uint32](self.levelData.getWorldStartCount())) shl 32)
  self.levelData.recordStartUp()
  self.levelData.setLevelName(levelName)
  Biome.ResetInstanceData()
  if not self.levelStorage.isNil:
    Biome.LoadInstanceData(self.levelStorage)
  Biome.refreshBiomes(self.levelData.getSeed())
  if not self.levelStorage.isNil:
    self.levelId = self.levelStorage.getLevelId()
  self.loadAutonomousEntities()

proc loadAutonomousEntities(self: Level) {.impl: "level_loadAutonomousEntities".} =
  self.autonomousEntities.setLen(0)
  for e in self.autonomousLoadedEntities:
    if e != nil:
      e.destruct()
  self.autonomousLoadedEntities.setLen(0)
  if not self.levelStorage.isNil:
    var data = self.levelStorage.loadData("AutonomousEntities")
    if data.len != 0:
      let input = StringByteInput(idx: 0, size: int32(data.len), buffer: addr data)
      let tag = NbtIo.read(input)
      if not tag.isNil:
        if not tag.getList("AutonomousEntityList").isNil:
          let list = tag.getList("AutonomousEntityList")
          var i = 0'i32
          while i < list.size():
            let e = EntityFactory.loadEntity(CompoundTag(list.get(i)))
            if not e.isNil:
              self.autonomousLoadedEntities.add e
            inc i

proc destruct(self: Level) {.impl: "level_destruct".} =
  AppPlatform.singleton().setSleepEnabled(true)
  self.tearingDown = true
  if self.exporting and self.levelStorage.isNil:
    TaskGroup.DISK.sync_DEPRECATED_ASK_TOMMO()
  self.saveGameData()
  if not self.levelStorage.isNil:
    Biome.SaveInstanceData(self.levelStorage)
  for l in self.listeners:
    l.onLevelDestruction()
  self.mapData.clear()
  self.netEventCallback = nil
  self.packetSender = nil
  for region in self.regions:
    for l in self.listeners:
      region.removeListener(l.get)
  self.listeners.setLen(0)
  for e in self.entitiesQueuedForRemoval:
    if e != nil:
      e.destruct()
  self.entitiesQueuedForRemoval.setLen(0)
  for player in self.activePlayers:
    if not player.isLocalPlayer():
      player.destroyRegion()
  for player in self.activePlayers:
    if player.isLocalPlayer():
      player.destroyRegion()
  self.taskGroup.flush()
  self.activePlayers.setLen(0)
  self.suspendedPlayers.setLen(0)

  let users = move(self.users)
  self.users = @[]
  for player in users:
    if player != nil:
      player.destruct()

  for dim in self.dimensions.values:
    dim.destruct()
  self.dimensions.clear()
  if not self.levelStorage.isNil:
    self.levelStorage.destruct()
  self.levelStorage = nil
  EntityFactory.clearDefinitionGroup()
  discard LevelChunk.trimMemoryPool()
  discard SubChunk.trimMemoryPool()

  for e in self.autonomousLoadedEntities:
    if e != nil:
      e.destruct()
  self.autonomousLoadedEntities.setLen(0)
  if not self.appPlatformListener.isNil:
    AppPlatformListener_destruct(self.appPlatformListener)

proc saveGameData(self: Level) {.impl: "level_saveGameData".} =
  self.savePlayers()
  self.saveAutonomousEntities()
  self.persistLevelData()
  self.lastSaveTime = getTimeS()

proc saveBiomeData(self: Level) {.impl: "level_saveBiomeData".} =
  if not self.levelStorage.isNil:
    Biome.SaveInstanceData(self.levelStorage)

proc setNetEventCallback(self: Level, callback: NetEventCallback) {.impl: "level_setNetEventCallback".} =
  self.netEventCallback = callback

proc setPacketSender(self: Level, sender: PacketSender) {.impl: "level_setPacketSender".} =
  self.packetSender = sender

proc forEachPlayer(self: Level, callback: proc (a0: Player): bool {.closure, raises: [].}) {.impl: "level_forEachPlayer".} =
  var i = 0
  while i < self.activePlayers.len:
    if not callback(self.activePlayers[i]):
      break
    inc i

proc removeAllPlayers(self: Level) {.impl: "level_removeAllPlayers".} =
  self.activePlayers.setLen(0)
  self.suspendedPlayers.setLen(0)

  let users = move(self.users)
  self.users = @[]
  for player in users:
    if player != nil:
      player.destruct()

proc createDimension(self: Level, id: DimensionId): Dimension {.impl: "level_createDimension".} =
  let existing = self.dimensions.getOrDefault(id)
  if not existing.isNil:
    return existing
  result = Dimension.createNew(id, self)
  result.init()
  self.dimensions.emplace(id, result)
  self.loadDimensionStructures(int32(ord(id)))

proc getDimension(self: Level, id: DimensionId): Dimension {.impl: "level_getDimension".} =
  self.dimensions.getOrDefault(id)

proc loadDimensionStructures(self: Level, dimensionId: int32) {.impl: "level_loadDimensionStructures".} =
  if not self.levelStorage.isNil:
    var data = self.levelStorage.loadData(Util.format("dimension%d", [fmtArg(dimensionId)]))
    if data.len != 0:
      let input = StringByteInput(idx: 0, size: int32(data.len), buffer: addr data)
      let tag = NbtIo.read(input)
      if not tag.isNil:

        let dim = self.dimensions.mgetOrPut(DimensionId(dimensionId), nil)
        dim.getChunkSource().readStructureTag(tag)

proc getPortalForcer(self: Level): PortalForcer {.impl: "level_getPortalForcer".} =
  self.portalForcer

proc requestPlayerChangeDimension(self: Level, player: Player, request: ref ChangeDimensionRequest) {.impl: "level_requestPlayerChangeDimension".} =
  if not (unowned(player) in self.changeDimensionRequests):
    player.unkf98 = 1
    player.lerpMotion(Vec3(x: 0'f32, y: 0'f32, z: 0'f32))
    self.changeDimensionRequests.emplace(unowned(player), request)
  self.handleChangeDimensionRequests()

proc handleChangeDimensionRequests(self: Level) {.impl: "level_handleChangeDimensionRequests".} =
  if self.changeDimensionRequests.len != 0 and self.finishedInitializing:
    var done: seq[Player]
    var node = self.changeDimensionRequests.firstNode()
    while node != 0:
      let player = self.changeDimensionRequests.nodeKey(node)
      let request = self.changeDimensionRequests.nodeVal(node)
      block handle:
        if request.toDimension != request.fromDimension:
          let uid = player.getUniqueID()
          if uid.id != -1:
            for dim in self.dimensions.values:
              let e = dim.fetchEntity(uid, false)
              if not e.isNil:
                if e.hasCategory(EntityCategory(1)):
                  player.fireDimensionChangedEvent(request.toDimension)
                  if self.playerChangeDimension(player, request[]):
                    done.add player
                  break handle
                break
        if not self.isPlayerSuspended(player):
          done.add player
      node = self.changeDimensionRequests.nextNode(node)
    for player in done:
      self.changeDimensionRequests.del(unowned(player))

proc entityChangeDimension(self: Level, entity: Entity, dimensionId: DimensionId) {.impl: "level_entityChangeDimension".} =
  let fromId = entity.getDimensionId()
  if fromId != dimensionId:
    if entity.hasCategory(EntityCategory(2)):
      entity.lerpTo(Vec3.ZERO, Vec2.ZERO, 0)
      entity.dropLeash(true, false)
    let dim = self.createDimension(dimensionId)
    let target = dim.translatePosAcrossDimension(entity.getPos(), fromId)
    entity.teleportTo(target, 0, 1)
    let tag = newCompoundTag()
    discard entity.save(tag)
    entity.remove()
    dim.transferEntity(target, tag)

proc sendMovePlayer(self: Level, player: Player) =
  let packet = MovePlayerPacket(unk4: 2, unk8: 1)
  packet.runtimeId = player.getRuntimeID()
  packet.pos = player.getPos()
  packet.rot = player.rot
  packet.yHeadRot = player.yHeadRot
  packet.mode = 1
  packet.onGround = player.onGround
  if player.ride.isNil:
    packet.ridingId = EntityRuntimeID(id: 0)
  else:
    packet.ridingId = player.ride.getRuntimeID()
  packet.unk38 = 0
  packet.unk3c = 0
  self.packetSender.send(player.clientId, packet)

proc moveAgentToPlayer(self: Level, player: Player) =
  let agent = player.getAgent()
  if not agent.isNil:
    discard self.moveAutonomousEntityTo(player.pos, agent.getUniqueID(), player.getRegion())

proc playerChangeDimension(self: Level, player: Player, request: var ChangeDimensionRequest): bool {.impl: "level_playerChangeDimension".} =
  let fromId = request.fromDimension
  var state = request.state
  if state == 0:
    let toId = request.toDimension
    let dim = self.createDimension(toId)
    if not self.clientSide:
      let agent = player.getAgent()
      if not agent.isNil:
        let chunk = player.getDimension().getChunkSource().getAvailableChunk(agent.chunkPos)
        self.removeAutonomousEntity(agent, chunk)
    player.unkf98 = 3
    player.suspendRegion()
    if not self.clientSide and request.usePortal:
      var target: Vec3
      if fromId == DimensionId.TheEnd:
        var spawn: BlockPos
        if player.hasRespawnPosition():
          spawn = player.getSpawnPosition()
        else:
          spawn = self.levelData.getSpawn()
        target = initVec3(spawn)
        player.unkf98 = 4
        request.respawn = true
      else:
        target = dim.translatePosAcrossDimension(player.getPos(), fromId)
      var portal = BlockPos(x: 0, y: 0, z: 0)
      if toId == DimensionId.TheEnd or fromId == DimensionId.TheEnd:
        request.position = target
      else:
        let forcer = self.portalForcer
        let dimId = dim.getId()
        if forcer.findPortal(dimId, initBlockPos(target), 0x80, portal):
          request.position = initVec3(portal)
        else:
          request.position = target
      player.sendEventPacket(newEventPacket(player, request.fromDimension, request.toDimension))
    player.fireWillChangeDimension()
    if not self.clientSide:
      var moved = false
      let level {.cursor.} = self
      var i = 0
      while i < self.activePlayers.len:
        let other = self.activePlayers[i]
        var go = true
        if other != player and other.getDimension().getId() == fromId:
          for e in level.globalEntities:
            if e.getDimension().getId() == fromId and e.getRegion() == player.getRegion():
              e.setRegion(other.getRegion())
          moved = true
          go = false
        if not go:
          break
        inc i
      if not moved:
        var orphans: seq[Entity]
        for e in self.globalEntities:
          if e.getDimension().getId() == fromId and e.getRegion() == player.getRegion():
            orphans.add e
        for e in orphans:
          let at = self.globalEntities.find(e)
          if at >= 0:
            self.globalEntities[at] = self.globalEntities[^1]
            self.globalEntities.setLen(self.globalEntities.len - 1)
    player.destroyRegion()
    player.setPos(request.position)
    player.lerpTo(Vec3.ZERO, Vec2.ZERO, 0)
    if not self.clientSide:
      let packet = ChangeDimensionPacket(unk4: 2, unk8: 1, dimension: int32(ord(toId)), pos: request.position,
        respawn: request.respawn)
      self.packetSender.send(player.clientId, packet)
      if not player.isLocalPlayer():
        player.unkf9c = true
    player.unk1088 = 0
    player.prepareRegion(dim.getChunkSource())
    player.fireDimensionChanged()
    request.state = 1
    state = 1
  if state == 1:
    if not self.clientSide and request.usePortal:
      let region = player.getRegion()
      if not region.hasChunksAt(initBlockPos(player.pos.x, player.pos.y, player.pos.z), 0x20):
        return false
      if fromId != DimensionId.TheEnd:
        self.portalForcer.force(player)
      player.setPos(player.getPos())
      player.lerpTo(Vec3.ZERO, Vec2.ZERO, 0)
      self.sendMovePlayer(player)
      request.usePortal = false
    let region = player.getRegion()
    let p0 = player.getPos()
    let lo = initBlockPos(Vec3(x: p0.x + -16.0'f32, y: p0.y + -16.0'f32, z: -16.0'f32 + p0.z))
    let p1 = player.getPos()
    let hi = initBlockPos(Vec3(x: p1.x + 16.0'f32, y: p1.y + 16.0'f32, z: 16.0'f32 + p1.z))
    if not region.hasChunksAt(lo, hi):
      return false
    if not request.respawn:
      if not self.clientSide:
        self.moveAgentToPlayer(player)
      else:
        let packet = PlayerActionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), face: 0, action: 0xe,
          runtimeId: player.getRuntimeID())
        self.packetSender.send(packet)
      player.unkf98 = 0
      return true
    request.state = 2
    state = 2
  if state == 2:
    if not player.hasTeleportDestination:
      return false
    player.unkf98 = 0
    player.respawn()
    if not self.clientSide:
      self.moveAgentToPlayer(player)
    self.sendMovePlayer(player)
    return true
  false

proc removeAutonomousEntity(self: Level, entity: Entity, chunk: LevelChunk) {.impl: "level_removeAutonomousEntity".} =
  if chunk.isNil:
    return
  let at = self.autonomousEntities.find(entity)
  if at >= 0:
    self.autonomousEntities[at] = self.autonomousEntities[^1]
    self.autonomousEntities.setLen(self.autonomousEntities.len - 1)
    let taken = self.borrowEntity(entity.getUniqueID(), chunk)
    if not taken.isNil:
      self.removeEntityReferences(entity, false)
      self.autonomousLoadedEntities.add taken
      entity.added = false

proc getSharedSpawnPos(self: Level): BlockPos {.impl: "level_getSharedSpawnPos".} =
  self.levelData.getSpawn()

proc moveAutonomousEntityTo(self: Level, pos: Vec3, id: EntityUniqueID, region: BlockSource): Entity {.impl: "level_moveAutonomousEntityTo".} =
  var i = 0
  while i < self.autonomousEntities.len:
    let e = self.autonomousEntities[i]
    if e.getUniqueID().id == id.id:
      if not e.isNil:
        let chunk = region.getChunkAt(initBlockPos(pos))
        if chunk.isNil:
          return nil
        let oldPos = initChunkPos(e.getPos())
        e.teleportTo(pos, 0, 1)
        if not chunk.hasEntity(e):
          let oldChunk = e.getDimension().getChunkSource().getAvailableChunk(oldPos)
          chunk.addEntity(oldChunk.removeEntity(e))
        return e
    inc i
  i = 0
  while i < self.autonomousLoadedEntities.len:
    let e = self.autonomousLoadedEntities[i]
    if e.getUniqueID().id == id.id:
      e.teleportTo(pos, 0, 1)
      discard self.addAutonomousEntity(region, e)
      self.autonomousLoadedEntities.delete(i)
      return e
    inc i
  nil

proc getPlayer(self: Level, id: EntityUniqueID): Player {.impl: "level_getPlayer".} =
  if id.id != -1:
    for dim in self.dimensions.values:
      let e = dim.fetchEntity(id, false)
      if not e.isNil:
        if e.hasCategory(EntityCategory(1)):
          return Player(e)
        return nil
  nil

proc isPlayerSuspended(self: Level, player: Player): bool {.impl: "level_isPlayerSuspended".} =
  for p in self.suspendedPlayers:
    if p.uuid.hi == player.uuid.hi and p.uuid.lo == player.uuid.lo:
      return true
  for s in self.playerSuspensions:
    if s.uuid.hi == player.uuid.hi and s.uuid.lo == player.uuid.lo:
      return true
  false

proc handlePlayerSuspension(self: Level) {.impl: "level_handlePlayerSuspension".} =
  var i = 0
  while i < self.playerSuspensions.len:
    let s = self.playerSuspensions[i]
    if s.state == 1:
      self.resumePlayer(s.uuid)
    elif s.state == 0:
      self.suspendPlayer(s.uuid)
    inc i
  self.playerSuspensions.setLen(0)

proc suspendPlayer(self: Level, uuid: MceUUID) {.impl: "level_suspendPlayer".} =
  var i = 0
  while i < self.activePlayers.len:
    let player = self.activePlayers[i]
    if player.uuid.hi == uuid.hi and player.uuid.lo == uuid.lo:
      self.suspendedPlayers.add player
      self.activePlayers.delete(i)
      player.onSuspension()
      self.runtimeIdMap.del(player.getRuntimeID())
      return
    inc i

proc resumePlayer(self: Level, uuid: MceUUID) {.impl: "level_resumePlayer".} =
  var i = 0
  while i < self.suspendedPlayers.len:
    let player = self.suspendedPlayers[i]
    if player.uuid.hi == uuid.hi and player.uuid.lo == uuid.lo:
      self.activePlayers.add unowned(player)
      self.suspendedPlayers.delete(i)
      self.runtimeIdMap.emplace(player.getRuntimeID(), player.getUniqueID())
      return
    inc i

proc saveAllMapData(self: Level) {.impl: "level_saveAllMapData".} =
  if not self.levelStorage.isNil:
    for map in self.mapData.values:
      self.saveMapData(map)

proc saveMapData(self: Level, map: MapItemSavedData) {.impl: "level_saveMapData".} =
  let tag = newCompoundTag()
  map.save(tag)
  var data = ""
  let output = StringByteOutput(buffer: addr data)
  Tag.writeNamedTag(tag.getName(), tag, output)
  self.levelStorage.saveData("map_" & $map.getMapId().id, data)

proc saveDimensionStructures(self: Level) {.impl: "level_saveDimensionStructures".} =
  if not self.levelStorage.isNil:
    for id, dim in self.dimensions.pairs:
      let key = Util.format("dimension%d", [fmtArg(int32(id))])
      let tag = dim.getChunkSource().getStructureTag()
      if not tag.isNil:
        self.levelStorage.saveData(key, tag)

proc checkAndHandleMaterial(self: Level, bb: AABB, material: MaterialType, entity: Entity): bool {.impl: "level_checkAndHandleMaterial".} =
  let region = entity.getRegion()
  let b = bb.flooredCopy(0.0'f32, 1.0'f32)
  if not region.hasChunksAt(b):
    return false
  var found = false
  var push = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  var x = ftoi(b.min.x)
  if x != ftoi(b.max.x):
    while true:
      let yEnd = ftoi(b.max.y)
      var y = ftoi(b.min.y)
      while y != yEnd:
        var z = ftoi(b.min.z)
        let zEnd = ftoi(b.max.z)
        if z != zEnd:
          while true:
            if region.getMaterial(x, y, z).isType(material):
              let id = region.getBlockID(x, y, z)
              blockOf(id.value).handleEntityInside(region, BlockPos(x: x, y: y, z: z), entity, push)
              found = true
            inc z
            if z == zEnd:
              break
        inc y
      inc x
      if x == ftoi(b.max.x):
        break
  let length = sqrt(push.z * push.z + push.x * push.x + push.y * push.y)
  if 0'f32 < length:
    if 0.0001'f32 <= length:
      let s = 1.0'f32 / length
      push.x = push.x * s
      push.y = push.y * s
      push.z = push.z * s
    else:
      push = Vec3.ZERO
    entity.velocity.x = push.x * 0.014'f32 + entity.velocity.x
    entity.velocity.y = push.y * 0.014'f32 + entity.velocity.y
    entity.velocity.z = push.z * 0.014'f32 + entity.velocity.z
  found

proc checkMaterial(self: Level, bb: AABB, material: MaterialType, entity: Entity): bool {.impl: "level_checkMaterial".} =
  let region = entity.getRegion()
  let b = bb.flooredCopy(0.0'f32, 1.0'f32)
  if region.hasChunksAt(b):
    var x = ftoi(b.min.x)
    while x != ftoi(b.max.x):
      var y = ftoi(b.min.y)
      while y != ftoi(b.max.y):
        var z = ftoi(b.min.z)
        while z != ftoi(b.max.z):
          if region.getMaterial(x, y, z).isType(material):
            return true
          inc z
        inc y
      inc x
  false

proc updateSleepingPlayerList(self: Level) {.impl: "level_updateSleepingPlayerList".} =
  discard

proc syncTime(self: Level, time: int32) {.impl: "level_syncTime".} =
  if not self.clientSide:
    self.packetSender.send(SetTimePacket(unk4: 2, unk8: 1, time: time))

proc isClientSide(self: Level): bool {.impl: "level_isClientSide".} =
  self.clientSide

proc cleanupDisconnectedPlayers(self: Level) {.impl: "level_cleanupDisconnectedPlayers".} =
  var i = 0
  while i < self.users.len:
    let player = self.users[i]
    if not player.isRemoved():
      inc i
      continue
    if player.isRiding():
      player.stopRiding(true, true)
    for l in self.listeners:
      l.onEntityRemoved(player)
    if self.hitResult.entity == Entity(player):
      self.hitResult.kind = HitResultType(3)
      self.hitResult.entity = nil
    if not self.clientSide:
      self.runtimeIdMap.del(player.getRuntimeID())
      self.playerList.del(player.uuid)
      self.sendAll(newPlayerListPacket(player.uuid))
    var at = self.activePlayers.find(player)
    if at < 0:
      at = self.suspendedPlayers.find(player)
      if at >= 0:
        self.suspendedPlayers.delete(at)
    else:
      self.activePlayers.delete(at)
    self.users.delete(i)
    for l in self.listeners:
      l.playerListChanged()
    player.destruct()

proc onPlayerDeath(self: Level, player: Player, source: EntityDamageSource) {.impl: "level_onPlayerDeath".} =
  if not self.clientSide:
    var killerType = 1'i32
    if not source.getDamagingEntity().isNil:
      killerType = int32(source.getDamagingEntity().getEntityTypeId())
    let cause = source.getCause()
    player.sendEventPacket(newEventPacket(player, killerType, cause))
    let msg = source.getDeathMessage(player.unkfb0, player)
    self.sendAll(TextPacket.createTranslated(msg.message, msg.params))
    player.setRespawnDimensionId(DimensionId(0))
    player.updateTeleportDestPos()
    player.recheckSpawnPosition()

proc tick(self: Level) {.impl: "level_tick".} =
  self.tickCounts = TickCounts()
  self.tickEntities()
  if self.levelData.getCurrentTick().t mod 20 == 0:
    for i in 1 ..< 57:
      let j = int(self.random.genrand_int32() mod uint32(i + 1))
      if i != j:
        swap(Level.tickingChunksOffset[i], Level.tickingChunksOffset[j])
    var i = 1
    while i < self.activePlayers.len:
      let j = int(self.random.genrand_int32() mod uint32(i + 1))
      if i != j:
        swap(self.activePlayers[i], self.activePlayers[j])
      inc i
  if not self.clientSide:
    if self.levelData.getSpawnMobs():
      if self.activePlayers.len != 0:
        let players = int32(self.activePlayers.len)
        let n = if 0 < players: players else: 1'i32
        self.mobSpawnTick = self.mobSpawnTick + 1
        if 10 div n <= self.mobSpawnTick:
          self.mobSpawnTick = 0
          let level {.cursor.} = self
          self.taskGroup.queue(
            proc (): bool {.closure, raises: [].} =
              if level.activePlayers.len != 0:
                let count = uint32(level.activePlayers.len)
                let pick = if count == 0: 0'u32 else: level.random.genrand_int32() mod count
                level.spawner[].tick(level.activePlayers[pick])
              true,
            nil, 1, -1)
    if not self.clientSide:
      if self.levelData.gameRules.getBool(GameRules.DO_DAYLIGHT_CYCLE):
        let t = self.levelData.getTime() + 1
        self.levelData.setTime(t mod 0x2ee00)
      let now = self.levelData.getCurrentTick().t
      if cast[int64](now - self.lastTimeSyncTick) >= 0x100'i64:
        self.syncTime(self.levelData.getTime())
        self.lastTimeSyncTick = now
  for dim in self.dimensions.values:
    dim.tick()
  self.backgroundTickSeasons()
  self.levelData.incrementTick()
  var p = 0
  while p < self.activePlayers.len:
    self.activePlayers[p].moveView()
    inc p
  p = 0
  while p < self.activePlayers.len:
    discard self.activePlayers[p].tickWorld(self.levelData.getCurrentTick())
    inc p
  self.saveSomeChunks()
  for e in self.entitiesQueuedForRemoval:
    if e != nil:
      e.destruct()
  self.entitiesQueuedForRemoval.setLen(0)
  for dim in self.dimensions.values:
    if not dim.blockSource.isNil:
      dim.getCircuitSystem()[].updateDependencies(dim.blockSource)
  if 30.0 <= getTimeS() - self.lastSaveTime:
    self.saveGameData()
  self.handlePlayerSuspension()
  self.cleanupDisconnectedPlayers()
  self.handleChangeDimensionRequests()
  self.publishCounts()

proc tickEntities(self: Level) {.impl: "level_tickEntities".} =
  self.tickTemporaryPointers()
  var i = 0
  while i < self.globalEntities.len:
    let e = self.globalEntities[i]
    if e.isRemoved():
      let at = self.globalEntities.find(e)
      if at >= 0:
        self.globalEntities[at] = self.globalEntities[^1]
        self.globalEntities.setLen(self.globalEntities.len - 1)
      dec i
    else:
      e.posPrev = e.pos
      e.rotPrev = e.rot
      let dim = self.dimensions.getOrDefault(e.getDimensionId())
      e.setRegion(dim.getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD())
      discard e.tick(e.getRegion())
      if not self.clientSide:
        e.sendMotionPacketIfNeeded()
    inc i
  i = 0
  while i < self.autonomousEntities.len:
    let e = self.autonomousEntities[i]
    if e.isRemoved():
      let at = self.autonomousEntities.find(e)
      if at >= 0:
        self.autonomousEntities[at] = self.autonomousEntities[^1]
        self.autonomousEntities.setLen(self.autonomousEntities.len - 1)
      dec i
    inc i
  var n = self.delayedRemovals.len
  while n != 0:
    let k = n - 1
    let left = self.delayedRemovals[k][1]
    self.delayedRemovals[k][1] = left - 1
    if left < 2:

      let doomed = self.delayedRemovals[k][0].get
      if doomed != nil:
        doomed.destruct()
      self.delayedRemovals.delete(k)
    n = k

proc getCurrentTick(self: Level): Tick {.impl: "level_getCurrentTick".} =
  self.levelData.getCurrentTick()

proc getGameRules(self: Level): var GameRules {.impl: "level_getGameRules".} =
  self.levelData.gameRules

proc setTime(self: Level, time: int32) {.impl: "level_setTime".} =
  self.levelData.setTime(time mod 0x2ee00)

proc getTime(self: Level): int32 {.impl: "level_getTime".} =
  self.levelData.getTime()

proc backgroundTickSeasons(self: Level) {.impl: "level_backgroundTickSeasons".} =
  let level {.cursor.} = self
  self.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    let view = player.chunkSource
    if not view.isNil:
      var tries = 10
      while true:
        let chunks = addr view.getArea().chunks
        let count = uint32(view.getArea().chunks.len)
        let pick = if count == 0: 0'u32 else: level.random.genrand_int32() mod count
        let chunk = chunks[][pick]
        if not chunk.isNil and (int32(chunk.getState()) and 0xff) == 8 and chunk.checkSeasonsPostProcessDirty():
          discard chunk.applySeasonsPostProcess(player.getRegion())
          break
        dec tries
        if tries == 0:
          break
    true)

proc saveSomeChunks(self: Level) {.impl: "level_saveSomeChunks".} =
  if self.savingChunk:
    return
  if self.levelStorage.isNil:
    return
  var tries = 0
  while true:
    if self.activePlayers.len == 0:
      break
    let count = uint32(self.activePlayers.len)
    let pick = if count == 0: 0'u32 else: self.random.genrand_int32() mod count
    let player = self.activePlayers[pick]
    if player.isNil or not player.isRegionValid():
      break
    let region = player.getRegion()
    let cp = initChunkPos(player.pos)
    let off = Level.tickingChunksOffset[self.random.genrand_int32() mod 0x39'u32]
    let chunk = region.getChunk(ChunkPos(x: off.x + cp.x, z: off.z + cp.z))
    if not chunk.isNil and chunk.needsSaving(0x3c, 300):
      self.chunkSaveQueue.add LevelChunkQueuedSavingElement(priority: -1, pos: chunk.getPosition(),
        dimensionId: player.getDimensionId())
      stdPushHeap(self.chunkSaveQueue, saveLess)
      break
    inc tries
    if 0x1d < tries:
      break
  if self.chunkSaveQueue.len != 0:
    self.savingChunk = true
    let level {.cursor.} = self
    self.taskGroup.queue(
      proc (): bool {.closure, raises: [].} =
        let top = level.chunkSaveQueue[0]
        stdPopHeap(level.chunkSaveQueue, saveLess)
        level.chunkSaveQueue.setLen(level.chunkSaveQueue.len - 1)
        let dim = level.dimensions.getOrDefault(top.dimensionId)
        if not dim.isNil:
          var i = 0
          while i < level.activePlayers.len:
            let chunk = level.activePlayers[i].getRegion().getChunk(top.pos)
            if not chunk.isNil and chunk.getDimensionId() == top.dimensionId and chunk.needsSaving(0, 0):
              if dim.chunkSource.saveLiveChunk(chunk):
                break
            inc i
        level.savingChunk = false
        true,
      nil, 1, -1)

proc directTickEntities(self: Level, region: BlockSource) {.impl: "level_directTickEntities".} =
  discard

proc getRandomPlayer(self: Level): Player {.impl: "level_getRandomPlayer".} =
  if self.activePlayers.len == 0:
    return nil
  let count = uint32(self.activePlayers.len)
  let pick = if count == 0: 0'u32 else: self.random.genrand_int32() mod count
  self.activePlayers[pick]

proc saveDirtyChunks(self: Level) {.impl: "level_saveDirtyChunks".} =
  for dim in self.dimensions.values:
    let source = dim.getChunkSource()
    let stored = source.getStoredChunks2()
    for held in stored[].values:
      let chunk = held.getChunk()
      if chunk.isDirty() and (int32(chunk.getState()) and 0xff) == 8:
        discard source.saveLiveChunk(chunk)

proc loadPlayer(self: Level, player: Player) {.impl: "level_loadPlayer".} =
  self.activePlayers.add unowned(player)
  self.users.add player
  player.setPlayerGameType(self.levelData.getGameType())
  var tag: CompoundTag = nil
  if not self.levelStorage.isNil:
    tag = self.levelStorage.loadLocalPlayerData()
  if not tag.isNil:
    let posList = tag.getList("Pos")
    let x = posList.getFloat(0)
    let y = posList.getFloat(1)
    let z = posList.getFloat(2)
    player.setPos(Vec3(x: x, y: y, z: z))
    var dimensionId = 0'i32
    if tag.contains("DimensionId"):
      let saved = tag.getInt("DimensionId")
      if cast[uint32](saved) < 3'u32:
        dimensionId = saved
    let dim = self.createDimension(DimensionId(dimensionId))
    player.prepareRegion(dim.getChunkSource())
    player.initMethod = EntityInitializationMethod(1)
    player.reload()
    discard player.load(tag)
    if not player.hasRespawnPosition():
      player.setRespawnPosition(self.levelData.getSpawn(), false)
    let riding = tag.getCompound(Entity.RIDING_TAG)
    if not riding.isNil:
      let mount = EntityFactory.loadEntity(riding)
      if not mount.isNil:
        if self.addEntity(player.getRegion(), mount).isNil:

          mount.destruct()

        discard player.startRiding(nil)
    self.levelData.clearLoadedPlayerTag()
  else:
    player.respawn()
    let dim = self.createDimension(DimensionId(0))
    player.prepareRegion(dim.getChunkSource())
    player.initMethod = EntityInitializationMethod(2)
    player.reload()
  for dim in self.dimensions.values:
    let map = dim.getEntityIdMap()
    let node = map[].findNode(player.getUniqueID())
    if node != 0:
      map[].nodeVal(node).remove()
  self.playerList.emplace(player.uuid, initPlayerListEntry(player))

proc validatePlayerName(self: Level, player: Player) {.impl: "level_validatePlayerName".} =
  discard

proc getLevelData(self: Level): LevelData {.impl: "level_getLevelData".} =
  self.levelData

proc findPath(self: Level, entity: Entity, target: Entity, maxDist: float32, canPassDoors: bool, canOpenDoors: bool, avoidWater: bool, canFloat: bool, avoidDamageBlocks: bool): Path {.impl: "level_findPath".} =
  var finder = initPathFinder(entity.getRegion(), canPassDoors, canOpenDoors, avoidWater, canFloat, avoidDamageBlocks)
  result = finder.findPath(entity, target, maxDist)
  destruct(finder)

proc findPath(self: Level, entity: Entity, x: int32, y: int32, z: int32, maxDist: float32, canPassDoors: bool, canOpenDoors: bool, avoidWater: bool, canFloat: bool, avoidDamageBlocks: bool): Path {.impl: "level_findPathV2".} =
  var finder = initPathFinder(entity.getRegion(), canPassDoors, canOpenDoors, avoidWater, canFloat, avoidDamageBlocks)
  result = finder.findPath(entity, x, y, z, maxDist)
  destruct(finder)

proc broadcastLevelEvent(self: Level, event: LevelEvent, pos: Vec3, data: int32, player: Player) {.impl: "level_broadcastLevelEvent".} =
  if not self.clientSide:
    let packet = levelEventPacket(int32(cast[int16](int32(event) and 0xffff)), pos, data)
    if player.isNil:
      self.sendAll(packet)
    else:
      self.sendExcept(player.clientId, packet)

proc playSound(self: Level, region: BlockSource, sound: LevelSoundEvent, pos: Vec3, data: int32, entityType: EntityType, isBabyMob: bool, isGlobal: bool) {.impl: "level_playSound".} =
  let local = self.getPrimaryLocalPlayer()
  if not local.isNil:
    if local.getDimensionId() == region.getDimensionId():
      var i = 0
      while i < self.listeners.len:
        self.listeners[i].levelSoundEvent(sound, pos, data, entityType, isBabyMob, isGlobal)
        inc i

proc getPrimaryLocalPlayer(self: Level): Player {.impl: "level_getPrimaryLocalPlayer".} =
  var i = 0
  while i < self.activePlayers.len:
    if self.activePlayers[i].isLocalPlayer():
      return self.activePlayers[i]
    inc i
  nil

proc playSound(self: Level, sound: LevelSoundEvent, pos: Vec3, data: int32, entityType: EntityType, isBabyMob: bool, isGlobal: bool) {.impl: "level_playSoundV2".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].levelSoundEvent(sound, pos, data, entityType, isBabyMob, isGlobal)
    inc i

proc playSynchronizedSound(self: Level, region: BlockSource, sound: LevelSoundEvent, pos: Vec3, data: int32, entityType: EntityType, isBabyMob: bool, isGlobal: bool) {.impl: "level_playSynchronizedSound".} =
  if self.clientSide:
    self.sendAll(soundPacket(sound, pos, data, entityType, isBabyMob, isGlobal))
  else:
    self.broadcastSoundEvent(region, sound, pos, data, entityType, isBabyMob, isGlobal)

proc broadcastSoundEvent(self: Level, region: BlockSource, sound: LevelSoundEvent, pos: Vec3, data: int32, entityType: EntityType, isBabyMob: bool, isGlobal: bool) {.impl: "level_broadcastSoundEvent".} =
  if not self.clientSide:
    let local = self.getPrimaryLocalPlayer()
    if not local.isNil:
      if local.getDimensionId() == region.getDimensionId():
        var i = 0
        while i < self.listeners.len:
          self.listeners[i].levelSoundEvent(sound, pos, data, entityType, isBabyMob, isGlobal)
          inc i
    let packet = soundPacket(sound, pos, data, entityType, isBabyMob, isGlobal)
    if not isGlobal:
      region.getDimension2().sendPacketForPosition(initBlockPos(pos), packet, self.getPrimaryLocalPlayer())
    else:
      let first = self.getPrimaryLocalPlayer()
      if first.isNil:
        self.sendEveryone(packet)
      else:
        self.sendExcept(first.clientId, packet)

proc broadcastDimensionEvent(self: Level, region: BlockSource, event: LevelEvent, pos: Vec3, data: int32, player: Player) {.impl: "level_broadcastDimensionEvent".} =
  if not self.clientSide:
    let packet = levelEventPacket(int32(cast[int16](int32(event) and 0xffff)), pos, data)
    region.getDimension2().sendBroadcast(packet, player)

proc handleLevelEvent(self: Level, event: LevelEvent, pos: Vec3, data: int32) {.impl: "level_handleLevelEvent".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].levelEvent(LevelEvent(int32(cast[int16](int32(event) and 0xffff))), pos, data)
    inc i

proc handleSoundEvent(self: Level, sound: LevelSoundEvent, pos: Vec3, data: int32, entityType: EntityType, isBabyMob: bool, isGlobal: bool) {.impl: "level_handleSoundEvent".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].levelSoundEvent(sound, pos, data, entityType, isBabyMob, isGlobal)
    inc i

proc handleSoundEvent(self: Level, name: string, pos: Vec3, volume: float32, pitch: float32) {.impl: "level_handleSoundEventV2".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].levelSoundEvent(name, pos, volume, pitch)
    inc i

proc handleStopSoundEvent(self: Level, name: string) {.impl: "level_handleStopSoundEvent".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].stopSoundEvent(name)
    inc i

proc handleStopAllSounds(self: Level) {.impl: "level_handleStopAllSounds".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].stopAllSounds()
    inc i

proc addTerrainParticle(self: Level, pos: Vec3, dir: Vec3, data: int32, blockPos: BlockPos): Particle {.impl: "level_addTerrainParticle".} =
  let r = blockPos.randomFloat()
  if self.listeners.len != 0:
    let seed = r * 65535.0'f32
    var i = 0
    while i < self.listeners.len:
      let particle = self.listeners[i].addParticle(ParticleType(0x12), pos, dir, (ftoi(seed) shl 16) or (data and 0xffff))
      if not particle.isNil:
        return particle
      inc i
  nil

proc addParticle(self: Level, particleType: ParticleType, pos: Vec3, dir: Vec3, data: int32): Particle {.impl: "level_addParticle".} =
  var i = 0
  while i < self.listeners.len:
    let particle = self.listeners[i].addParticle(particleType, pos, dir, data)
    if not particle.isNil:
      return particle
    inc i
  nil

proc addGlobalEntity(self: Level, region: BlockSource, entity: Entity): Entity {.impl: "level_addGlobalEntity".} =
  if self.addEntity(region, entity).isNil:

    if not entity.isNil:
      entity.destruct()
    return nil
  entity.setGlobal(true)
  self.globalEntities.add unowned(entity)
  entity

proc addAutonomousEntity(self: Level, region: BlockSource, entity: Entity): Entity {.impl: "level_addAutonomousEntity".} =
  if self.addEntity(region, entity).isNil:

    if not entity.isNil:
      entity.destruct()
    return nil
  entity.setAutonomous(true)
  if entity.isGlobal():
    self.globalEntities.add unowned(entity)
  self.autonomousEntities.add unowned(entity)
  entity

proc addEntity(self: Level, region: BlockSource, entity: Entity): Entity {.impl: "level_addEntity".} =
  if entity.isNil:
    return nil
  entity.level = region.getLevel2()
  entity.setRegion(region)
  let dim = region.getDimension2()
  if entity.getUniqueID() in dim.entityIdMap:
    return nil
  let uid = entity.getUniqueID()
  if uid.id != -1:
    for d in self.dimensions.values:
      let other = d.fetchEntity(uid, false)
      if not other.isNil:
        if other.hasCategory(EntityCategory(1)):
          return nil
        break
  if not entity.canExistInPeaceful() and not self.spawner[].getSpawnEnemies() and not entity.unk1da:
    return nil
  entity.unk1da = false
  if not entity.hasRuntimeID():
    entity.setRuntimeID(self.getNextRuntimeID())
  let registered = self.runtimeIdMap.emplace(entity.getRuntimeID(), entity.getUniqueID())
  let chunk = region.getChunk(initChunkPos(entity.pos))
  if chunk.isNil:
    if registered:
      self.runtimeIdMap.del(entity.getRuntimeID())
    return nil
  entity.added = true
  chunk.addEntity(entity)
  region.getDimension2().getEntityIdMap()[].emplace(entity.getUniqueID(), unowned(entity))
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].onEntityAdded(entity)
    inc i
  entity.reload()
  entity

proc getNextRuntimeID(self: Level): EntityRuntimeID {.impl: "level_getNextRuntimeID".} =
  self.lastRuntimeID = self.lastRuntimeID + 1
  EntityRuntimeID(id: cast[uint64](self.lastRuntimeID))

proc addPlayer(self: Level, player: Player) {.impl: "level_addPlayer".} =
  self.activePlayers.add unowned(player)
  self.users.add player
  if not self.clientSide:
    if not player.hasRuntimeID():
      player.setRuntimeID(self.getNextRuntimeID())
    self.runtimeIdMap.emplace(player.getRuntimeID(), player.getUniqueID())
    let entry = initPlayerListEntry(player)
    self.playerList.emplace(player.uuid, entry)
    self.packetSender.send(PlayerListPacket(unk4: 2, unk8: 1, entries: @[entry], action: 0))
    self.syncTime(self.levelData.getTime())
    player.setPlayerIndex(self.getNewPlayerId())
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].onEntityAdded(player)
    self.listeners[i].playerListChanged()
    inc i
  if not self.clientSide and self.levelData.isEduLevel():
    for map in self.mapData.values:
      discard map.addTrackedMapEntity(Entity(player), MapDecorationType(0))
  player.added = true
  if int32(player.initMethod) != 5:
    player.reload()

proc getNewPlayerId(self: Level): int32 {.impl: "level_getNewPlayerId".} =
  var taken = newSeq[bool](self.users.len)
  for player in self.users:
    let index = player.getPlayerIndex()
    if index >= 0 and index < taken.len: taken[index] = true
  for index, used in taken:
    if not used: return int32(index)
  int32(taken.len)

proc suspendPlayer(self: Level, player: Player) {.impl: "level_suspendPlayerV2".} =
  self.playerSuspensions.add PlayerSuspension(uuid: player.uuid, state: 0)

proc resumePlayer(self: Level, player: Player) {.impl: "level_resumePlayerV2".} =
  self.playerSuspensions.add PlayerSuspension(uuid: player.uuid, state: 1)

proc removeAllNonPlayerEntities(self: Level, keep: EntityUniqueID) {.impl: "level_removeAllNonPlayerEntities".} =
  for dim in self.dimensions.values:
    var doomed: seq[Entity]
    for e in dim.getEntityIdMap()[].values:
      if not e.hasCategory(EntityCategory(1)):
        if e.getUniqueID().id != keep.id:
          doomed.add e
    var n = doomed.len
    while n != 0:
      let e = doomed[n - 1]
      if not e.isRemoved():
        e.remove()
      self.removeEntityReferences(e, false)

      let taken = self.takeEntity(e.getUniqueID())
      if not taken.isNil:
        taken.destruct()
      dec n

proc forceRemoveEntity(self: Level, entity: Entity) {.impl: "level_forceRemoveEntity".} =
  if not entity.isRemoved():
    entity.remove()
  self.removeEntityReferences(entity, false)

  let taken = self.takeEntity(entity.getUniqueID())
  if not taken.isNil:
    taken.destruct()

proc fetchEntity(self: Level, id: EntityUniqueID, getRemoved: bool): Entity {.impl: "level_fetchEntity".} =
  if id.id != -1:
    for dim in self.dimensions.values:
      let e = dim.fetchEntity(id, getRemoved)
      if not e.isNil:
        return e
  nil

proc takeEntity(self: Level, id: EntityUniqueID): Entity {.impl: "level_takeEntity".} =
  if id.id != -1:
    for dim in self.dimensions.values:
      let e = dim.fetchEntity(id, true)
      if not e.isNil:
        if not e.isRemoved():
          e.remove()
        let chunk = e.getRegion().getChunk(e.chunkPos)
        if not chunk.isNil and chunk.hasEntity(e):
          return chunk.removeEntity(e)
        break
  nil

proc borrowEntity(self: Level, id: EntityUniqueID, chunk: LevelChunk): Entity {.impl: "level_borrowEntity".} =
  if id.id != -1:
    for dim in self.dimensions.values:
      let e = dim.fetchEntity(id, true)
      if not e.isNil:
        var home = chunk
        if home.isNil:
          home = e.getRegion().getChunk(e.chunkPos)
          if home.isNil:
            break
        if home.hasEntity(e):
          return home.removeEntity(e)
        break
  nil

proc getRuntimeEntity(self: Level, id: EntityRuntimeID, getRemoved: bool): Entity {.impl: "level_getRuntimeEntity".} =
  if id in self.runtimeIdMap:
    let uid = self.runtimeIdMap.getOrDefault(id)
    if uid.id != -1:
      for dim in self.dimensions.values:
        let e = dim.fetchEntity(uid, getRemoved)
        if not e.isNil:
          return e
    return nil
  var i = 0
  while i < self.activePlayers.len:
    let player = self.activePlayers[i]
    if not (player.isRemoved() and not getRemoved):
      if player.getRuntimeID().id == id.id:
        return player.get
    inc i
  nil

proc findPlayer(self: Level, predicate: proc (a0: Player): bool {.closure, raises: [].}): Player {.impl: "level_findPlayer".} =
  var i = 0
  while i < self.activePlayers.len:
    if predicate(self.activePlayers[i]):
      return self.activePlayers[i]
    inc i
  nil

proc removeEntityReferences(self: Level, entity: Entity, a1: bool) {.impl: "level_removeEntityReferences".} =
  if self.tearingDown:
    return
  if self.hitResult.entity == entity:
    self.hitResult.kind = HitResultType(3)
    self.hitResult.entity = nil
  if not a1:
    if entity.isRide():
      entity.removeAllRiders(true, false)
    if entity.isRiding():
      entity.stopRiding(true, true)
  if entity.isGlobal():
    let at = self.globalEntities.find(entity)
    if at >= 0:
      self.globalEntities[at] = self.globalEntities[^1]
      self.globalEntities.setLen(self.globalEntities.len - 1)
  let dim = self.dimensions.getOrDefault(entity.getDimensionId())
  if not dim.isNil:
    dim.getEntityIdMap()[].del(entity.getUniqueID())
  self.runtimeIdMap.del(entity.getRuntimeID())
  for l in self.listeners:
    l.onEntityRemoved(entity)

proc forceFlushRemovedPlayers(self: Level) {.impl: "level_forceFlushRemovedPlayers".} =
  self.cleanupDisconnectedPlayers()

proc levelCleanupQueueEntityRemoval(self: Level, entity: Entity, a1: bool) {.impl: "level_levelCleanupQueueEntityRemoval".} =
  self.removeEntityReferences(entity, a1)
  self.entitiesQueuedForRemoval.add entity

proc queueEntityRemoval(self: Level, entity: Entity, a1: bool) {.impl: "level_queueEntityRemoval".} =
  self.removeEntityReferences(entity, a1)
  self.entitiesQueuedForRemoval.add entity

proc registerTemporaryPointer(self: Level, p: var TickPtr) {.impl: "level_registerTemporaryPointer".} =
  self.temporaryPointers.incl addr p

proc unregisterTemporaryPointer(self: Level, p: var TickPtr) {.impl: "level_unregisterTemporaryPointer".} =
  self.temporaryPointers.excl addr p

proc getMob(self: Level, id: EntityUniqueID): Mob {.impl: "level_getMob".} =
  if id.id != -1:
    for dim in self.dimensions.values:
      let e = dim.fetchEntity(id, false)
      if not e.isNil:
        if e.hasCategory(EntityCategory(2)):
          return Mob(e)
        return nil
  nil

proc addListener(self: Level, listener: LevelListener) {.impl: "level_addListener".} =
  self.listeners.add unowned(listener)
  for region in self.regions:
    region.addListener(listener)

proc removeListener(self: Level, listener: LevelListener) {.impl: "level_removeListener".} =
  let at = self.listeners.find(listener)
  if at >= 0:
    self.listeners.delete(at)
  for region in self.regions:
    region.removeListener(listener)

proc tickTemporaryPointers(self: Level) {.impl: "level_tickTemporaryPointers".} =
  for p in self.temporaryPointers:
    p[].invalidate()

proc explode(self: Level, region: BlockSource, source: Entity, pos: Vec3, radius: float32, fire: bool, breaksBlocks: bool, maxResistance: float32) {.impl: "level_explode".} =
  if not self.clientSide:
    var ex: Explosion
    construct(ex, region, source, pos, radius, false)
    ex.setFire(fire)
    ex.setBreaking(breaksBlocks)
    ex.setMaxResistance(maxResistance)
    ex.explode()
    let blown = ex.getToBlow()
    let packet = ExplodePacket(unk4: 2, unk8: 1, pos: pos, radius: radius)
    var node = blown[].firstNode()
    while node != 0:
      packet.blocks.add blown[].nodeKey(node)
      node = blown[].nextNode(node)
    region.getDimension2().sendPacketForPosition(initBlockPos(pos), packet, nil)
    ex.finalizeExplosion()

proc denyEffect(self: Level, pos: Vec3) {.impl: "level_denyEffect".} =
  if not self.clientSide:
    self.sendAll(levelEventPacket(0x7d8, pos, 0))
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].levelSoundEvent(LevelSoundEvent(0x44), pos, -1, EntityType(1), false, false)
    inc i

proc potionSplash(self: Level, pos: Vec3, color: Color, instant: bool) {.impl: "level_potionSplash".} =
  if not self.clientSide:
    let data = (int32(ord(instant)) shl 24) or color.toARGB()
    self.sendAll(levelEventPacket(0x7d2, pos, data))

proc extinguishFire(self: Level, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "level_extinguishFire".} =
  let target = pos.neighbor(face)
  if region.getBlock(target).isType(Block.mFire):
    self.broadcastSoundEvent(region, LevelSoundEvent(0x3a), target.center(), -1, EntityType(1), false, false)
    discard region.removeBlock(target)
    return true
  false

proc setDifficulty(self: Level, difficulty: Difficulty) {.impl: "level_setDifficulty".} =
  if int32(self.levelData.getGameDifficulty()) != int32(difficulty):
    self.levelData.setGameDifficulty(difficulty)
    if not self.spawner.isNil:
      self.spawner[].setSpawnEnemies(int32(self.levelData.getGameDifficulty()) != 0)
      if not self.spawner[].getSpawnEnemies():
        for dim in self.dimensions.values:
          var snapshot: seq[Entity]
          for e in dim.getEntityIdMap()[].values:
            snapshot.add e
          for e in snapshot:
            if not e.isNil and not e.canExistInPeaceful():
              if not e.isRemoved():
                e.remove()
              self.removeEntityReferences(e, false)

              let taken = self.takeEntity(e.getUniqueID())
              if not taken.isNil:
                taken.destruct()
  self.persistLevelData()

proc saveLevelData(self: Level) {.impl: "level_saveLevelData".} =
  self.persistLevelData()

proc setMultiplayerGame(self: Level, multiplayerGame: bool) {.impl: "level_setMultiplayerGame".} =
  self.levelData.setMultiplayerGame(multiplayerGame)
  self.persistLevelData()

proc setLANBroadcast(self: Level, broadcast: bool) {.impl: "level_setLANBroadcast".} =
  self.levelData.setLANBroadcast(broadcast)
  self.persistLevelData()

proc setXBLBroadcast(self: Level, broadcast: bool) {.impl: "level_setXBLBroadcast".} =
  self.levelData.setXBLBroadcast(broadcast)
  self.persistLevelData()

proc setCommandsEnabled(self: Level, enabled: bool) {.impl: "level_setCommandsEnabled".} =
  self.levelData.setCommandsEnabled(enabled)
  if enabled:
    self.levelData.disableAchievements()
  self.persistLevelData()

proc animateTick(self: Level, entity: Entity) {.impl: "level_animateTick".} =
  let region = entity.getRegion()
  let origin = initBlockPos(entity.getPos())
  var n = 100
  while n != 0:
    let z1 = self.random.genrand_int32() and 0xf
    let z2 = self.random.genrand_int32() and 0xf
    let y1 = self.random.genrand_int32() and 0xf
    let y2 = self.random.genrand_int32() and 0xf
    let x1 = self.random.genrand_int32() and 0xf
    let x2 = self.random.genrand_int32() and 0xf
    let p = BlockPos(x: (cast[int32](x1) + origin.x) - cast[int32](x2), y: (cast[int32](y1) + origin.y) - cast[int32](y2),
      z: (cast[int32](z1) + origin.z) - cast[int32](z2))
    region.getBlock(p).animateTick(region, p, self.animateRandom)
    dec n

proc getSeed(self: Level): uint32 {.impl: "level_getSeed".} =
  self.levelData.getSeed()

proc setDefaultSpawn(self: Level, pos: BlockPos) {.impl: "level_setDefaultSpawn".} =
  self.levelData.setSpawn(pos)
  self.persistLevelData()

proc getDefaultSpawn(self: Level): BlockPos {.impl: "level_getDefaultSpawn".} =
  self.levelData.getSpawn()

proc broadcastEntityEvent(self: Level, entity: Entity, event: EntityEvent, data: int32) {.impl: "level_broadcastEntityEvent".} =
  if not self.clientSide:
    let packet = EntityEventPacket(unk4: 2, unk8: 1, runtimeId: entity.getRuntimeID(),
      eventId: cast[uint8](int32(event) and 0xff), data: data)
    entity.getRegion().getDimension2().sendBroadcast(packet, nil)

proc addBossEventListener(self: Level, listener: ptr BossEventListener) {.impl: "level_addBossEventListener".} =
  self.bossEventListeners.add listener

proc removeBossEventListener(self: Level, listener: ptr BossEventListener) {.impl: "level_removeBossEventListener".} =
  let at = self.bossEventListeners.find(listener)
  if at >= 0:
    self.bossEventListeners.delete(at)

proc broadcastBossEvent(self: Level, updateType: BossEventUpdateType, mob: Mob) {.impl: "level_broadcastBossEvent".} =
  for listener in self.bossEventListeners:

    if not listener.onBossEvent.isNil:
      listener.onBossEvent(updateType, mob)

proc hasLevelStorage(self: Level): bool {.impl: "level_hasLevelStorage".} =
  self.levelStorage != nil

proc getLevelStorage(self: Level): LevelStorage {.impl: "level_getLevelStorage".} =
  self.levelStorage

proc getLevelStorageConst(self: Level): LevelStorage {.impl: "level_getLevelStorageConst".} =
  self.levelStorage

proc getLevelDataConst(self: Level): LevelData {.impl: "level_getLevelDataConst".} =
  self.levelData

proc savePlayers(self: Level) {.impl: "level_savePlayers".} =
  if not self.levelStorage.isNil:
    var i = 0
    while i < self.activePlayers.len:
      self.levelStorage.save(self.activePlayers[i])
      inc i

proc saveAutonomousEntities(self: Level) {.impl: "level_saveAutonomousEntities".} =
  if not self.levelStorage.isNil:
    let root = newCompoundTag()
    let list = newListTag()
    for e in self.autonomousEntities:
      if not e.isRemoved():
        let tag = newCompoundTag()
        discard e.save(tag)
        list.add tag
    for e in self.autonomousLoadedEntities:
      let tag = newCompoundTag()
      discard e.save(tag)
      list.add tag
    root.put("AutonomousEntityList", list)
    self.levelStorage.saveData("AutonomousEntities", root)

proc getPlayerNames(self: Level): string {.impl: "level_getPlayerNames".} =
  result = $uint32(self.activePlayers.len) & ":"
  for player in self.users:
    result.add player.unkfb0
    result.add ','

proc getActivePlayerCount(self: Level): int32 {.impl: "level_getActivePlayerCount".} =
  int32(self.activePlayers.len)

proc getPlayer(self: Level, name: string): Player {.impl: "level_getPlayerV2".} =
  var i = 0
  while i < self.activePlayers.len:
    if self.activePlayers[i].unkfb0 == name:
      return self.activePlayers[i]
    inc i
  nil

proc getPlayer(self: Level, uuid: MceUUID): Player {.impl: "level_getPlayerV3".} =
  var i = 0
  while i < self.activePlayers.len:
    let u = self.activePlayers[i].uuid
    if u.hi == uuid.hi and u.lo == uuid.lo:
      return self.activePlayers[i]
    inc i
  nil

proc getNextPlayer(self: Level, id: EntityUniqueID, includeLocal: bool): Player {.impl: "level_getNextPlayer".} =
  var first = 0
  if not includeLocal and self.activePlayers.len != 0 and Player(self.getPrimaryLocalPlayer()) == self.activePlayers[0]:
    first = 1
    if first == self.activePlayers.len:
      return nil
  if self.activePlayers.len == 0:
    return nil
  var found: Player = nil
  var i = 0
  while true:
    if not found.isNil:
      return self.activePlayers[i]
    let p = self.activePlayers[i]
    if includeLocal:
      if id.id == p.getUniqueID().id:
        found = p
    else:
      var cur: Player = nil
      if Player(self.getPrimaryLocalPlayer()) != p:
        cur = found
        if id.id == p.getUniqueID().id:
          cur = p
      found = cur
    inc i
    if i == self.activePlayers.len:
      break
  if not found.isNil:
    return self.activePlayers[first]
  nil

proc getPrevPlayer(self: Level, id: EntityUniqueID, includeLocal: bool): Player {.impl: "level_getPrevPlayer".} =
  var notFound = true
  var last: Player = nil
  var match: Player = nil
  block search:
    if self.activePlayers.len != 0:
      var i = 0
      if includeLocal:
        var prev: Player = nil
        while true:
          let p = self.activePlayers[i]
          last = p
          if id.id == p.getUniqueID().id:
            match = p
            if not prev.isNil:
              notFound = false
              last = prev
              break search
          inc i
          prev = last
          if i == self.activePlayers.len:
            break
      else:
        while true:
          let p = self.activePlayers[i]
          if id.id == p.getUniqueID().id:
            match = p
            if not last.isNil:
              notFound = false
              break search
          if Player(self.getPrimaryLocalPlayer()) != p:
            last = p
          inc i
          if i == self.activePlayers.len:
            break
      notFound = true
  var res: Player = nil
  if not match.isNil:
    res = last
  if not notFound:
    res = last
  res

proc getNumRemotePlayers(self: Level): int32 {.impl: "level_getNumRemotePlayers".} =
  var i = 0
  while i < self.activePlayers.len:
    if not self.activePlayers[i].isLocalPlayer():
      inc result
    inc i

proc getRuntimePlayer(self: Level, id: EntityRuntimeID): Player {.impl: "level_getRuntimePlayer".} =
  let e = self.getRuntimeEntity(id, false)
  if not e.isNil and e.hasCategory(EntityCategory(1)):
    return Player(e)
  nil

proc getRandom(self: Level): var Random {.impl: "level_getRandom".} =
  self.random

proc getEventing(self: Level): MinecraftEventing {.impl: "level_getEventing".} =
  self.eventing

proc getStructureManager(self: Level): ptr StructureManager {.impl: "level_getStructureManager".} =
  self.structureManager

proc getPlayerColor(self: Level, player: Player): Color {.impl: "level_getPlayerColor".} =
  if not Level.playerColorsReady:
    let codes = [ColorFormat.BLUE, ColorFormat.RED, ColorFormat.WHITE, ColorFormat.GOLD, ColorFormat.GREEN,
      ColorFormat.AQUA, ColorFormat.YELLOW, ColorFormat.LIGHT_PURPLE, ColorFormat.DARK_AQUA, ColorFormat.DARK_PURPLE,
      ColorFormat.DARK_GREEN, ColorFormat.DARK_RED, ColorFormat.DARK_BLUE, ColorFormat.GRAY, ColorFormat.DARK_GRAY]
    for i in 0 ..< codes.len:
      Level.playerColors[i] = ColorFormat.ColorFromColorCode(codes[i])[]
    Level.playerColorsReady = true
  Level.playerColors[cast[uint32](player.getPlayerIndex()) mod 0xf'u32]

proc onSourceCreated(self: Level, region: BlockSource) {.impl: "level_onSourceCreated".} =
  self.regions.incl unowned(region)
  for l in self.listeners:
    region.addListener(l.get)

proc onSourceDestroyed(self: Level, region: BlockSource) {.impl: "level_onSourceDestroyed".} =
  self.regions.excl unowned(region)
  for l in self.listeners:
    region.removeListener(l.get)

proc onNewChunkFor(self: Level, player: Player, chunk: LevelChunk) {.impl: "level_onNewChunkFor".} =
  chunk.onLoaded(player.getRegion())
  var i = 0
  while i < self.autonomousLoadedEntities.len:
    let e = self.autonomousLoadedEntities[i]
    if chunk.getDimensionId() == e.getDimensionId() and chunk.isBlockInChunk(initBlockPos(e.pos)):
      discard self.addAutonomousEntity(player.getRegion(), e)
      self.autonomousLoadedEntities.delete(i)
    else:
      inc i
  for l in self.listeners:
    l.onNewChunkFor(player, chunk)

proc onChunkLoaded(self: Level, chunk: LevelChunk) {.impl: "level_onChunkLoaded".} =
  if chunk.checkSeasonsPostProcessDirty():
    discard chunk.applySeasonsPostProcess(chunk.getDimension().getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD())
  var nearest = 0x7fffffff'i32
  let level {.cursor.} = self
  chunk.getDimension().forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if not player.getRegion().getChunk(chunk.getPosition()).isNil:
      level.onNewChunkFor(player, chunk)
    let cp = initChunkPos(player.getPos())
    let dx = chunk.getPosition().x -% cp.x
    let dz = chunk.getPosition().z -% cp.z
    let d = dz *% dz +% dx *% dx
    if not (d > nearest):
      nearest = d
    true)
  for l in self.listeners:
    l.onChunkLoaded(chunk)
  if chunk.needsSaving(0, 0):
    self.chunkSaveQueue.add LevelChunkQueuedSavingElement(priority: nearest, pos: chunk.getPosition(),
      dimensionId: chunk.getDimensionId())
    stdPushHeap(self.chunkSaveQueue, saveLess)

proc onChunkDiscarded(self: Level, chunk: LevelChunk) {.impl: "level_onChunkDiscarded".} =
  if not self.tearingDown:
    var i = 0
    while i < self.autonomousEntities.len:
      let e = self.autonomousEntities[i]
      if chunk.isBlockInChunk(initBlockPos(e.pos)):
        self.removeAutonomousEntity(e, chunk)
        dec i
      inc i
  for e in chunk.getEntities():
    self.removeEntityReferences(e, true)
  var p = 0
  while p < self.activePlayers.len:
    let player = self.activePlayers[p]
    if player.isRegionValid():
      player.getRegion().onChunkDiscarded(chunk)
    inc p
  for dim in self.dimensions.values:
    dim.getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD().onChunkDiscarded(chunk)
  for l in self.listeners:
    l.onChunkUnloaded(chunk)

proc forEachPlayerConst(self: Level, callback: proc (a0: Player): bool {.closure, raises: [].}) {.impl: "level_forEachPlayerConst".} =
  var i = 0
  while i < self.activePlayers.len:
    if not callback(self.activePlayers[i]):
      break
    inc i

proc getUserCount(self: Level): int32 {.impl: "level_getUserCount".} =
  int32(self.users.len)

proc getUsers(self: Level): var seq[Player] {.impl: "level_getUsers".} =
  self.users

proc getUsersConst(self: Level): seq[Player] {.impl: "level_getUsersConst".} =
  self.users

proc destroyBlock(self: Level, region: BlockSource, pos: BlockPos, dropResources: bool): bool {.impl: "level_destroyBlock".} =
  let fb = region.getBlockAndData(pos)
  if fb.id.value == 0:
    return false

  let off = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  let at = v3(BlockPos(x: off.x + pos.x, y: off.y + pos.y, z: off.z + pos.z))
  if not self.clientSide:
    let packet = levelEventPacket(0x7d1, at, int32(fb.id.value) or (int32(fb.data) shl 8))
    region.getDimension2().sendBroadcast(packet, nil)
  let blk = blockOf(fb.id.value)
  if not blk.isNil and dropResources:
    blk.spawnResources(region, pos, int32(fb.data), 1.0'f32, 0)
  region.setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)

proc getSpawner(self: Level): ptr Spawner {.impl: "level_getSpawner".} =
  if self.spawner.isNil: nil else: addr self.spawner[]

proc getProjectileFactory(self: Level): ptr ProjectileFactory {.impl: "level_getProjectileFactory".} =
  if self.projectileFactory.isNil: nil else: addr self.projectileFactory[]

proc getEntityDefinitions(self: Level): EntityDefinitionGroup {.impl: "level_getEntityDefinitions".} =
  self.entityDefinitions

proc getBehaviorTreeGroup(self: Level): ptr BehaviorTreeGroup {.impl: "level_getBehaviorTreeGroup".} =
  if self.behaviorTreeGroup.isNil: nil else: addr self.behaviorTreeGroup[]

proc getBehaviorFactory(self: Level): BehaviorFactory {.impl: "level_getBehaviorFactory".} =
  self.behaviorFactory

proc setIsClientSide(self: Level, isClientSide: bool) {.impl: "level_setIsClientSide".} =
  self.clientSide = isClientSide

proc getVillages(self: Level): Villages {.impl: "level_getVillages".} =
  self.villages

proc getPlayerList(self: Level): var HashMap[MceUUID, PlayerListEntry] {.impl: "level_getPlayerList".} =
  self.playerList

proc getGlobalEntities(self: Level): var seq[Unowned[Entity]] {.impl: "level_getGlobalEntities".} =
  self.globalEntities

proc getAutonomousEntities(self: Level): var seq[Unowned[Entity]] {.impl: "level_getAutonomousEntities".} =
  self.autonomousEntities

proc getAutonomousActiveEntity(self: Level, id: EntityUniqueID): Entity {.impl: "level_getAutonomousActiveEntity".} =
  for e in self.autonomousEntities:
    if e.getUniqueID().id == id.id:
      return e
  nil

proc getAutonomousInactiveEntity(self: Level, id: EntityUniqueID): Entity {.impl: "level_getAutonomousInactiveEntity".} =
  for e in self.autonomousLoadedEntities:
    if e.getUniqueID().id == id.id:
      return e
  nil

proc getAutonomousEntity(self: Level, id: EntityUniqueID): Entity {.impl: "level_getAutonomousEntity".} =
  for e in self.autonomousEntities:
    if e.getUniqueID().id == id.id:
      if not e.isNil:
        return e
      break
  for e in self.autonomousLoadedEntities:
    if e.getUniqueID().id == id.id:
      return e
  nil

proc getAutonomousLoadedEntities(self: Level): var seq[Entity] {.impl: "level_getAutonomousLoadedEntities".} =
  self.autonomousLoadedEntities

proc getPacketSender(self: Level): PacketSender {.impl: "level_getPacketSender".} =
  self.packetSender

proc sendFixedInventoryUpdatePacket(self: Level) {.impl: "level_sendFixedInventoryUpdatePacket".} =
  let items = self.levelData.getFixedInventory2().getItems()
  self.sendAll(ContainerSetContentPacket(unk4: 2, unk8: 1, containerId: 0x7b, targetId: EntityUniqueID(id: 0), items: copyItems(items),
    hotbar: @[]))

proc getFixedInventory(self: Level): FixedInventoryContainer {.impl: "level_getFixedInventory".} =
  self.levelData.getFixedInventory2()

proc getNetEventCallback(self: Level): NetEventCallback {.impl: "level_getNetEventCallback".} =
  self.netEventCallback

proc getHitResult(self: Level): var HitResult {.impl: "level_getHitResult".} =
  self.hitResult

proc getAdventureSettings(self: Level): var AdventureSettings {.impl: "level_getAdventureSettings".} =
  self.levelData.adventureSettings

proc getGameRulesConst(self: Level): GameRules {.impl: "level_getGameRulesConst".} =
  self.levelData.gameRules

proc getTearingDown(self: Level): bool {.impl: "level_getTearingDown".} =
  self.tearingDown

proc setFixedInventorySlot(self: Level, slot: int32, item: ItemInstance) {.impl: "level_setFixedInventorySlot".} =
  self.levelData.getFixedInventory2().setItem(slot, item)

proc getFixedInventorySlot(self: Level, slot: int32): ItemInstance {.impl: "level_getFixedInventorySlot".} =
  self.levelData.getFixedInventory().getItem(slot)

proc getFixedInventorySlotCount(self: Level): int32 {.impl: "level_getFixedInventorySlotCount".} =
  self.levelData.getFixedInventory2().getContainerSize()

proc setFixedInventorySlotCount(self: Level, count: int32) {.impl: "level_setFixedInventorySlotCount".} =
  self.levelData.getFixedInventory2().setContainerSize(count)

proc setFinishedInitializing(self: Level) {.impl: "level_setFinishedInitializing".} =
  self.finishedInitializing = true

proc getLootTables(self: Level): var LootTables {.impl: "level_getLootTables".} =
  self.lootTables

proc takePicture(self: Level, image: var MceImageBuffer, camera: Entity, target: Entity, options: ScreenshotOptions) {.impl: "level_takePicture".} =
  for l in self.listeners:
    l.takePicture(image, camera, target, options)

proc upgradeStorageVersion(self: Level, version: StorageVersion) {.impl: "level_upgradeStorageVersion".} =
  if not self.levelStorage.isNil:
    self.levelData.setStorageVersion(version)
    self.levelStorage.saveLevelData(self.levelData)

proc onAppSuspended(self: Level) {.impl: "level_onAppSuspended".} =
  self.saveGameData()
  if not self.levelStorage.isNil:
    Biome.SaveInstanceData(self.levelStorage)
    if not self.levelStorage.isNil:
      if not self.clientSide:
        for dim in self.dimensions.values:
          let source = dim.getChunkSource()
          for rc in source.getStoredChunks2()[].values:
            let chunk = rc.getChunk()
            if chunk.isDirty() and (int32(chunk.getState()) and 0xff) == 8:
              discard source.saveLiveChunk(chunk)
      for dim in self.dimensions.values:
        dim.chunkSource.flushPendingWrites()
      if not self.levelStorage.isNil:
        self.levelStorage.syncAndSuspendStorage()
  discard LevelChunk.trimMemoryPool()
  discard SubChunk.trimMemoryPool()

proc waitAsyncSuspendWork(self: Level) {.impl: "level_waitAsyncSuspendWork".} =
  for dim in self.dimensions.values:
    dim.chunkSource.flushPendingWrites()
  if not self.levelStorage.isNil:
    self.levelStorage.syncAndSuspendStorage()

proc destroyEffect(self: Level, pos: BlockPos, fullBlock: FullBlock, dir: Vec3, data: int32) {.impl: "level_destroyEffect".} =
  if fullBlock.id.value != 0:
    var n = data
    if n < 1:
      n = int32(blockOf(fullBlock.id.value).hasProperty(BlockProperty(0x200000))) or 4
    let fn = float32(n)
    var x = 0'i32
    while true:
      if 1 < n:

        var y = 1'i32
        while true:
          var z = 0'i32
          while true:
            let px = float32(pos.x) + (float32(x) + 0.5'f32) / fn
            let py = float32(pos.y) + (float32(y) + 0.5'f32) / fn
            let pz = (float32(z) + 0.5'f32) / fn + float32(pos.z)
            let vx = ((px + -0.5'f32) - float32(pos.x)) * 0.2'f32 + dir.x
            let vy = ((py + -0.5'f32) - float32(pos.y)) * 0.2'f32 + dir.y
            let vz = ((pz + -0.5'f32) - float32(pos.z)) * 0.2'f32 + dir.z
            let raw = int32(fullBlock.id.value) or (int32(fullBlock.data) shl 8)
            let r = pos.randomFloat()
            var i = 0
            while i < self.listeners.len:
              if not self.listeners[i].addParticle(ParticleType(0x12), Vec3(x: px, y: py, z: pz), Vec3(x: vx, y: vy, z: vz),
                  (ftoi(r * 65535.0'f32) shl 16) or raw).isNil:
                break
              inc i
            inc z
            if z == n:
              break
          inc y
          if y == n:
            break
      inc x
      if x == n:
        break

proc getDifficulty(self: Level): Difficulty {.impl: "level_getDifficulty".} =
  self.levelData.getGameDifficulty()

proc isMultiplayerGame(self: Level): bool {.impl: "level_isMultiplayerGame".} =
  self.levelData.isMultiplayerGame()

proc hasLANBroadcast(self: Level): bool {.impl: "level_hasLANBroadcast".} =
  self.levelData.hasLANBroadcast()

proc hasXBLBroadcast(self: Level): bool {.impl: "level_hasXBLBroadcast".} =
  self.levelData.hasXBLBroadcast()

proc hasCommandsEnabled(self: Level): bool {.impl: "level_hasCommandsEnabled".} =
  self.levelData.hasCommandsEnabled()

proc getSpecialMultiplier(self: Level, dimensionId: DimensionId): float32 {.impl: "level_getSpecialMultiplier".} =
  let difficulty = int32(self.levelData.getGameDifficulty())
  let time = self.levelData.getTime()
  let moon = self.dimensions.getOrDefault(dimensionId).getMoonBrightness()
  var res = 0'f32
  if difficulty != 0:
    var f = float32(time) + -0.5'f32
    let over = 1.0'f32 < f
    f = maxss(f, 0'f32)
    f = f * 0.25'f32
    let timeFactor = if over: 0.25'f32 else: f
    let base = 0.75'f32 + timeFactor
    var g = 0.25'f32 * moon
    let capped = timeFactor < g
    g = maxss(g, 0'f32)
    var extra = (if capped: timeFactor else: g) + (if difficulty == 3: 0.5'f32 else: 0.375'f32)
    if difficulty == 1:
      extra = extra * 0.5'f32
    let regional = float32(difficulty) * (base + extra)
    if regional >= 2.0'f32:
      res = 1.0'f32
      if not (regional > 4.0'f32):
        res = (regional + -2.0'f32) * 0.5'f32
  res

proc getNewUniqueID(self: Level): EntityUniqueID {.impl: "level_getNewUniqueID".} =
  self.lastUniqueID = self.lastUniqueID + 1
  EntityUniqueID(id: self.lastUniqueID)

proc isExporting(self: Level): bool {.impl: "level_isExporting".} =
  self.exporting

proc setIsExporting(self: Level, exporting: bool) {.impl: "level_setIsExporting".} =
  self.exporting = exporting

proc setSavedData(self: Level, id: string, data: SavedData) {.impl: "level_setSavedData".} =
  self.savedDataStorage.set(id, data)

proc getSavedData(self: Level): SavedDataStorage {.impl: "level_getSavedData".} =
  self.savedDataStorage

proc doesMapExist(self: Level, id: EntityUniqueID): bool {.impl: "level_doesMapExist".} =
  let node = self.mapData.findNode(id)
  if node != 0 and not self.mapData.nodeVal(node).isNil:
    return true
  self.loadMapData(id)

proc loadMapData(self: Level, id: EntityUniqueID): bool {.impl: "level_loadMapData".} =
  if not self.levelStorage.isNil:
    var data = self.levelStorage.loadData("map_" & $id.id)
    if data.len != 0:
      let input = StringByteInput(idx: 0, size: int32(data.len), buffer: addr data)
      let tag = NbtIo.read(input)
      if not tag.isNil:
        let map = newMapItemSavedData(id)
        map.load(tag)
        if map.unk59:
          MapItem.renderBiomePreviewMap(self.dimensions.getOrDefault(DimensionId(map.unk18)), map)
        self.mapData.emplace(id, map)
        return true
  false

proc getMapSavedData(self: Level, id: EntityUniqueID): MapItemSavedData {.impl: "level_getMapSavedData".} =
  let node = self.mapData.findNode(id)
  if node != 0:
    return self.mapData.nodeVal(node)
  discard self.loadMapData(id)

  self.getMapSavedData(id)

proc requestMapInfo(self: Level, id: EntityUniqueID) {.impl: "level_requestMapInfo".} =
  if self.clientSide:
    if self.mapData.findNode(id) != 0:
      return
    self.sendAll(MapInfoRequestPacket(unk4: 2, unk8: 1, mapId: id))
    self.mapData.emplace(id, nil)

proc createMapSavedData(self: Level, id: EntityUniqueID): MapItemSavedData {.impl: "level_createMapSavedData".} =
  if id.id != -1:
    return self.createMapSavedData2(id)
  let count = cast[uint32]((MapConstants.MAX_SCALE - MapConstants.DEFAULT_SCALE) + 1)
  var ids: seq[EntityUniqueID]
  if count != 0:
    ids.setLen(int(count))
    var i = 0
    while i < ids.len:
      self.lastUniqueID = self.lastUniqueID + 1
      ids[i] = EntityUniqueID(id: self.lastUniqueID)
      inc i
  self.createMapSavedData(ids)

proc createMapSavedData(self: Level, ids: seq[EntityUniqueID]): MapItemSavedData {.impl: "level_createMapSavedDataV2".} =
  var first: MapItemSavedData = nil
  if ids.len != 0:
    let base = MapConstants.DEFAULT_SCALE
    var prev: MapItemSavedData = nil
    var i = 0
    while i < ids.len:
      let id = ids[i]
      let map = self.createMapSavedData2(id)
      map.scale = cast[int8](base + int32(i))
      if not prev.isNil:
        prev.setParentMapId(id)
      if i == 0:
        first = map
      inc i
      prev = map
  first

proc createMapSavedData2(self: Level, id: EntityUniqueID): MapItemSavedData {.impl: "level_createMapSavedData2".} =
  self.mapData.del(id)
  self.mapData.emplace(id, newMapItemSavedData(id))
  let map = self.mapData.mgetOrPut(id, nil)
  if not self.clientSide and self.levelData.isEduLevel():
    var i = 0
    while i < self.activePlayers.len:
      discard map.addTrackedMapEntity(self.activePlayers[i].get, MapDecorationType(0))
      inc i
  map

proc getScreenshotsFolder(self: Level): string {.impl: "level_getScreenshotsFolder".} =
  if not self.levelStorage.isNil:
    return self.levelStorage.getFullPath() & "/screenshots/"
  AppPlatform.singleton().getCurrentStoragePath() & "/screenshots/" & self.levelId & "/"

proc getLevelId(self: Level): string {.impl: "level_getLevelId".} =
  self.levelId

proc setLevelId(self: Level, id: string) {.impl: "level_setLevelId".} =
  self.levelId = id

proc getClientResourcePackManager(self: Level): ResourcePackManager {.impl: "level_getClientResourcePackManager".} =
  nil

proc getServerResourcePackManager(self: Level): ResourcePackManager {.impl: "level_getServerResourcePackManager".} =
  nil

proc onRegionDestroyed(self: Level, region: BlockSource) {.impl: "level_onRegionDestroyed".} =
  for dim in self.dimensions.values:
    for e in dim.getEntityIdMap()[].values:
      if e.getRegion() == region:
        let cp = e.chunkPos
        var other: Player = nil
        var i = 0
        while i < self.activePlayers.len:
          let player = self.activePlayers[i]
          if player.isRegionValid() and player.getRegion() != region and
              not player.getRegion().getChunk(cp).isNil:
            other = player
            break
          inc i
        if not other.isNil:
          e.setRegion(other.getRegion())
