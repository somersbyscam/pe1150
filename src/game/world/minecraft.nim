import api

proc construct(self: Minecraft, app: IMinecraftApp, gameCallbacks: GameCallbacks, skinInfoFactory: var SkinInfoFactory, soundPlayer: SoundPlayer, api: MinecraftApiApi, whitelist: var Whitelist, opsList: var OpsList, filePathManager: ptr FilePathManager, maxPlayerIdleTime: int64, eventing: MinecraftEventing) {.impl: "minecraft_construct".} =
  self.gameCallbacks = gameCallbacks
  self.skinInfoFactory = addr skinInfoFactory
  self.soundPlayer = soundPlayer
  self.api = api
  self.eventing = eventing
  self.resourceLoader = nil
  self.structureManager = nil
  self.whitelist = addr whitelist
  self.opsList = addr opsList
  self.unk38 = ""
  self.filePathManager = filePathManager
  self.leaveGame = false
  self.lastFrameDuration = 0.0
  self.lastUpdateTime = 0.0
  self.maxPlayerIdleTime = maxPlayerIdleTime
  self.gameSession = nil
  self.commands = nil
  self.app = app
  self.networkHandler = newNetworkHandler()
  self.networkStatistics = nil
  self.packetSender = newLoopbackPacketSender(self.networkHandler)
  self.simTimer = create(Timer)
  self.simTimer[] = initTimer(20.0'f32)
  self.realTimer = create(Timer)
  self.realTimer[] = initTimer(20.0'f32)
  self.privateKeyManager = newPrivateKeyManager(CryptoAsymmetricSystem(5))
  self.levelSource = newExternalFileLevelStorageSource(self.filePathManager)
  let owner {.cursor.} = self
  self.resourceLoader = newResourcePackManager(proc (): string {.closure, raises: [].} =
    owner.filePathManager[].getResourcePacksPath())
  self.structureManager = create(StructureManager)
  self.structureManager[] = initStructureManager()

proc destruct(self: Minecraft) {.impl: "minecraft_destruct".} =
  if self.realTimer != nil:
    dealloc(self.realTimer)
  self.realTimer = nil
  if self.simTimer != nil:
    dealloc(self.simTimer)
  self.simTimer = nil
  if self.gameSession != nil:
    destruct(self.gameSession[])
    dealloc(self.gameSession)
  self.gameSession = nil
  if self.commands != nil:
    destruct(self.commands[])
    dealloc(self.commands)
  self.commands = nil

  if self.levelSource != nil:
    self.levelSource.destruct()
  self.levelSource = nil
  if self.privateKeyManager != nil:
    self.privateKeyManager.destruct()
  self.privateKeyManager = nil
  if self.packetSender != nil:
    self.packetSender.destruct()
  self.packetSender = nil
  if self.networkStatistics != nil:
    self.networkStatistics.destruct()
  self.networkStatistics = nil
  if self.networkHandler != nil:
    self.networkHandler.destruct()
  self.networkHandler = nil
  if self.structureManager != nil:
    reset(self.structureManager[])
    dealloc(self.structureManager)
  self.structureManager = nil
  if self.resourceLoader != nil:
    self.resourceLoader.destruct()
  self.resourceLoader = nil

proc initAsDedicatedServer(self: Minecraft) {.impl: "minecraft_initAsDedicatedServer".} =
  let terrain = newTextureAtlas(ResourceLocation(path: "terrain.meta", fileSystem: ResourceFileSystem(4), unk8: ""), self.resourceLoader, nil)
  let items = newTextureAtlas(ResourceLocation(path: "items.meta", fileSystem: ResourceFileSystem(4), unk8: ""), self.resourceLoader, nil)
  BlockGraphics.setTextureAtlas(terrain)
  Item.setTextureAtlas(items)
  self.init(true)

proc getResourceLoader(self: Minecraft): ResourcePackManager {.impl: "minecraft_getResourceLoader".} =
  self.resourceLoader

proc init(self: Minecraft, isDedicatedServer: bool) {.impl: "minecraft_init".} =
  let automation = self.app.getAutomationClient()
  let fresh = create(MinecraftCommands)
  construct(fresh[], self, automation)
  let old = self.commands
  self.commands = fresh
  if old != nil:
    destruct(old[])
    dealloc(old)
  self.lastUpdateTime = getTimeS()
  if not Minecraft.initialized:
    Minecraft.initialized = true
    Material.initMaterials()
    Block.initBlocks()
    MobEffect.initEffects()
    Potion.initPotions()
    Enchant.initEnchants()
    Item.addBlockItems()
    Item.registerItems()
    Item.initServerData(self.resourceLoader)
    ProjectileFactory.initFactory()
    Biome.initBiomes()
    BlockEntity.initBlockEntities()
    if isDedicatedServer:
      PotionBrewing.initPotionBrewing()

proc isInitialized(self: Minecraft): bool {.impl: "minecraft_isInitialized".} =
  Minecraft.initialized

proc dropGameSession(self: Minecraft) =
  if self.gameSession != nil:
    self.gameCallbacks.onLevelExit()
    let old = self.gameSession
    self.gameSession = nil
    if old != nil:
      destruct(old[])
      dealloc(old)
  self.gameCallbacks.onGameSessionReset()

proc teardown(self: Minecraft) {.impl: "minecraft_teardown".} =
  self.dropGameSession()
  let source = self.levelSource
  self.levelSource = nil
  if source != nil:
    source.destruct()
  let commands = self.commands
  self.commands = nil
  if commands != nil:
    destruct(commands[])
    dealloc(commands)

proc resetGameSession(self: Minecraft) {.impl: "minecraft_resetGameSession".} =
  self.dropGameSession()

proc setLeaveGame(self: Minecraft) {.impl: "minecraft_setLeaveGame".} =
  self.leaveGame = true

proc stopGame(self: Minecraft) {.impl: "minecraft_stopGame".} =
  self.networkHandler.disconnect()
  self.networkHandler.getServerLocator().stopAnnouncingServer()
  self.dropGameSession()

proc setGameModeReal(self: Minecraft, gameType: GameType) {.impl: "minecraft_setGameModeReal".} =
  let session = self.gameSession
  if session != nil:
    let level = session.level
    let sender = PacketSender(self.packetSender)
    var gameMode: GameMode
    if int32(gameType) == 1:
      gameMode = newGameMode(sender, level)
    else:
      gameMode = newSurvivalMode(sender, level)
    session[].setGameMode(gameMode)
  self.gameCallbacks.onGameModeChanged()

proc createGameMode(self: Minecraft, gameType: GameType, level: Level): GameMode {.impl: "minecraft_createGameMode".} =
  let sender = PacketSender(self.packetSender)
  if int32(gameType) == 1:
    newGameMode(sender, level)
  else:
    newSurvivalMode(sender, level)

proc storageState(storage: LevelStorage): LevelStorageState =
  if storage != nil:
    storage.getState()
  else:
    LevelStorageState(code: 6, message: "")

proc validateLevel(self: Minecraft, levelId: string, levelName: string, settings: LevelSettings): bool {.impl: "minecraft_validateLevel".} =
  let storage = self.levelSource.createLevelStorage(levelId, "", "")
  let state = storageState(storage)
  result = true
  if state.code == 0:
    let data = newLevelData()
    discard storage.loadLevelData(data)
    result = data.getNetworkVersion() <= SharedConstants.NetworkProtocolVersion
    data.destruct()
  if storage != nil:
    storage.destruct()

proc createLevel(self: Minecraft, levelId: string, levelName: string, a2: string, a3: string, settings: LevelSettings, resourcePackManager: ResourcePackManager): CreateLevelResult {.impl: "minecraft_createLevel".} =
  let storage = self.levelSource.createLevelStorage(levelId, a2, a3)
  let state = storageState(storage)
  var level: Level = nil
  if state.code == 0:
    level = newServerLevel(self.soundPlayer, storage, levelName, settings, self.eventing, self.resourceLoader, resourcePackManager, self.structureManager[], self.commands[])
  elif storage != nil:
    storage.destruct()
  result.code = state.code
  result.message = state.message
  result.level = level

proc getStructureManager(self: Minecraft): ptr StructureManager {.impl: "minecraft_getStructureManager".} =
  self.structureManager

proc getCommands(self: Minecraft): ptr MinecraftCommands {.impl: "minecraft_getCommands".} =
  self.commands

proc update(self: Minecraft): bool {.impl: "minecraft_update".} =
  self.simTimer[].advanceTime()
  self.realTimer[].advanceTime()
  self.networkHandler.runEvents()
  if self.gameSession != nil and self.gameSession.serverNetworkHandler != nil and self.maxPlayerIdleTime > 0:
    let now = steadyClockNowNs()
    var idle: seq[NetworkIdentifier]
    for connection in self.networkHandler.getConnections():
      if self.maxPlayerIdleTime *% 1000000000'i64 < now -% connection.unka8:
        idle.add connection.id
    for id in idle:
      let message = "disconnectionScreen.timeout"
      if self.gameSession != nil and self.gameSession.serverNetworkHandler != nil:
        self.gameSession.serverNetworkHandler.disconnectClient(id, message, false)
      if self.networkHandler != nil:
        self.networkHandler.closeConnection(id, message)
  var simTicks = self.simTimer[].getTicks()
  while simTicks != 0:
    if self.gameSession != nil:
      self.gameSession[].tick()
    dec simTicks
  let realTicks = self.realTimer[].getTicks()
  var i = 0'i32
  while i != realTicks:
    self.tickRealtime(i, realTicks - 1)
    inc i
    result = true
  let now = getTimeS()
  self.lastFrameDuration = now - self.lastUpdateTime
  self.lastUpdateTime = now
  if self.gameSession != nil and self.gameSession.level != nil:
    if self.gameSession.level.hasLevelStorage():
      if self.gameSession.level.getLevelStorage().isCorrupted():
        self.leaveGame = true

proc getServerNetworkHandler(self: Minecraft): ServerNetworkHandler {.impl: "minecraft_getServerNetworkHandler".} =
  if self.gameSession == nil:
    return nil
  self.gameSession.serverNetworkHandler

proc disconnectClient(self: Minecraft, id: NetworkIdentifier, message: string) {.impl: "minecraft_disconnectClient".} =
  if self.gameSession != nil and self.gameSession.serverNetworkHandler != nil:
    self.gameSession.serverNetworkHandler.disconnectClient(id, message, false)
  if self.networkHandler != nil:
    self.networkHandler.closeConnection(id, message)

proc tickSimtime(self: Minecraft, a0: int32, a1: int32) {.impl: "minecraft_tickSimtime".} =
  if self.gameSession != nil:
    self.gameSession[].tick()

type
  ProfilerScopeTimer = object
    parent: ptr ProfilerScopeTimer
    time: float64
    frameTime: float64
    scope: int32

proc tickRealtime(self: Minecraft, a0: int32, a1: int32) {.impl: "minecraft_tickRealtime".} =
  var timer: ProfilerScopeTimer
  timer.scope = 1
  timer.parent = cast[ptr ProfilerScopeTimer](MinecraftGame.profilerScopeTop)
  MinecraftGame.profilerScopeTop = addr timer
  let start = getTimeS()
  timer.time = -start
  if timer.parent != nil:
    timer.parent.time = start + timer.parent.time
  timer.frameTime = timer.time
  if self.leaveGame:
    self.leaveGame = false
    self.gameCallbacks.onLevelCorrupt()
  if self.networkStatistics != nil:
    self.networkStatistics.tick()
  self.networkHandler.update()
  self.gameCallbacks.onTick(a0, a1)
  let now = getTimeS()
  timer.time = now + timer.time
  timer.frameTime = now + timer.frameTime
  if timer.parent != nil:
    timer.parent.time = timer.parent.time - now
  MinecraftGame.profilerScopeTop = timer.parent
  ProfilerLite.gProfilerLiteInstance.endScope(ProfilerLiteScope(timer.scope), timer.time, timer.frameTime)

proc getLevel(self: Minecraft): Level {.impl: "minecraft_getLevel".} =
  if self.gameSession == nil:
    return nil
  self.gameSession.level

proc setSimTimePause(self: Minecraft, pause: bool) {.impl: "minecraft_setSimTimePause".} =
  self.simTimer[].stepTick(int32(ord(pause)) * 2 - 1)
  self.realTimer[].resetTimePassed()
  if self.gameSession != nil and self.gameSession.level != nil:
    self.gameSession.level.simPaused = pause

proc setSimTimeScale(self: Minecraft, scale: float32) {.impl: "minecraft_setSimTimeScale".} =
  var factor = 1.0'f32
  if zfNe(scale, 1.0'f32):
    factor = scale * self.simTimer[].getTimeScale()
  self.simTimer[].setTimeScale(factor)

proc getSimPaused(self: Minecraft): bool {.impl: "minecraft_getSimPaused".} =
  self.simTimer[].stepping()

proc postServerUpdate(self: Minecraft) {.impl: "minecraft_postServerUpdate".} =
  discard

proc isModded(self: Minecraft): bool {.impl: "minecraft_isModded".} =
  false

proc isOnlineClient(self: Minecraft): bool {.impl: "minecraft_isOnlineClient".} =
  if self.gameSession == nil or self.gameSession.level == nil:
    return false
  self.gameSession.level.isClientSide()

proc getNetworkStatistics(self: Minecraft): NetworkStatistics {.impl: "minecraft_getNetworkStatistics".} =
  self.networkStatistics

proc hostMultiplayer(self: Minecraft, playerName: string, level: Level, gameMode: GameMode, player: Player, uuid: MceUUID, callback: NetEventCallback, a6: int32, a7: bool, a8: bool, a9: bool, a10: seq[string], a11: string, a12: int32, a13: int32, a14: int32, a15: int32, a16: HashMap[PackIdVersion, string]) {.impl: "minecraft_hostMultiplayer".} =
  self.dropGameSession()
  self.networkHandler.disconnect()
  discard self.networkHandler.host(a12, a13, a14 +% a15)
  let locator = self.networkHandler.getServerLocator()
  let handler = newServerNetworkHandler(self.gameCallbacks, level, gameMode, self.networkHandler, self.privateKeyManager, locator, PacketSender(self.packetSender), self.skinInfoFactory[], self.whitelist[], self.opsList[], player, uuid, a6, a9, a10, a11, a14, self.commands[], self.api, self.app, a16)
  if a7:
    handler.allowIncomingConnections(playerName, a8)
  self.setGameModeReal(level.getLevelData().getGameType())
  let fresh = create(GameSession)
  construct(fresh[], self.networkHandler, handler, self.packetSender, callback, level, gameMode)
  let old = self.gameSession
  self.gameSession = fresh
  if old != nil:
    destruct(old[])
    dealloc(old)
  ServerCommands.setupStandardServer(self, "", "")

proc setupServerCommands(self: Minecraft, a0: string, a1: string) {.impl: "minecraft_setupServerCommands".} =
  ServerCommands.setupStandardServer(self, a0, a1)

proc usesNonLocalConnection(self: Minecraft, id: NetworkIdentifier): bool {.impl: "minecraft_usesNonLocalConnection".} =
  not self.networkHandler.isLocalConnectionId(id)

proc getNetworkHandler(self: Minecraft): NetworkHandler {.impl: "minecraft_getNetworkHandler".} =
  self.networkHandler

proc startClientGame(self: Minecraft, callback: NetEventCallback) {.impl: "minecraft_startClientGame".} =
  let fresh = create(GameSession)
  construct(fresh[], self.networkHandler, callback, self.packetSender)
  let old = self.gameSession
  self.gameSession = fresh
  if old != nil:
    destruct(old[])
    dealloc(old)

proc activateWhitelist(self: Minecraft) {.impl: "minecraft_activateWhitelist".} =
  if self.gameSession.serverNetworkHandler != nil:
    self.gameSession.serverNetworkHandler.activateWhitelist()

proc getLevelSource(self: Minecraft): LevelStorageSource {.impl: "minecraft_getLevelSource".} =
  self.levelSource

proc getNetEventCallback(self: Minecraft): NetEventCallback {.impl: "minecraft_getNetEventCallback".} =
  if self.gameSession == nil:
    return nil
  self.gameSession[].getNetEventCallback()

proc getPacketSender(self: Minecraft): PacketSender {.impl: "minecraft_getPacketSender".} =
  PacketSender(self.packetSender)

proc getServerLocator(self: Minecraft): RakNetServerLocator {.impl: "minecraft_getServerLocator".} =
  self.networkHandler.getServerLocator()

proc getServerLocatorConst(self: Minecraft): RakNetServerLocator {.impl: "minecraft_getServerLocatorConst".} =
  self.networkHandler.getServerLocator()

proc getNetworkHandlerConst(self: Minecraft): NetworkHandler {.impl: "minecraft_getNetworkHandlerConst".} =
  self.networkHandler

proc getGameMode(self: Minecraft): GameMode {.impl: "minecraft_getGameMode".} =
  if self.gameSession == nil:
    return nil
  self.gameSession.gameMode

proc getEventing(self: Minecraft): MinecraftEventing {.impl: "minecraft_getEventing".} =
  self.eventing

proc onClientCreatedLevel(self: Minecraft, level: Level) {.impl: "minecraft_onClientCreatedLevel".} =
  self.gameSession[].setLevel(level)

proc getTimer(self: Minecraft): ptr Timer {.impl: "minecraft_getTimer".} =
  self.simTimer
