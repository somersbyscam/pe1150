import api

proc construct(self: ServerLevel, soundPlayer: SoundPlayer, levelStorage: LevelStorage, levelName: string, settings: LevelSettings, eventing: MinecraftEventing, serverResourcePackManager: ResourcePackManager, clientResourcePackManager: ResourcePackManager, structureManager: var StructureManager, commands: var MinecraftCommands) {.impl: "serverlevel_construct".} =
  construct(Level(self), soundPlayer, levelStorage, levelName, settings, false, eventing, serverResourcePackManager,
    structureManager)
  self.allPlayersAreSleeping = false
  self.serverResourcePackManager = serverResourcePackManager
  self.clientResourcePackManager = clientResourcePackManager
  self.commands = addr commands
  self.spawner[].setSpawnEnemies(int32(self.levelData.getGameDifficulty()) != 0)
  let resourcePacks = clientResourcePackManager.getStack(ResourcePackStackType(1)).getStack()
  var i = 0
  while i < resourcePacks.len:
    resourcePacks[i].gatherResourcePackTelemetry(self.getEventing(), int32(i))
    inc i
  let behaviorPacks = serverResourcePackManager.getStack(ResourcePackStackType(2)).getStack()
  i = 0
  while i < behaviorPacks.len:
    behaviorPacks[i].gatherBehaviorPackTelemetry(self.getEventing(), int32(i))
    inc i
  self.tradeTables.reload(self)

proc updateSleepingPlayerList(self: ServerLevel) {.impl: "serverlevel_updateSleepingPlayerList".} =
  let before = self.allPlayersAreSleeping
  self.allPlayersAreSleeping = 0 < self.getActivePlayerCount()
  let level {.cursor.} = self
  self.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if player.isSleeping():
      return true
    if player.getDimension().isNaturalDimension():
      level.allPlayersAreSleeping = false
      return false
    true)
  if not before and self.allPlayersAreSleeping:
    self.broadcastLevelEvent(LevelEvent(0x2648), Vec3.ZERO, 0, nil)
    self.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
      player.setAllPlayersSleeping()
      true)

proc awakenAllPlayers(self: ServerLevel) {.impl: "serverlevel_awakenAllPlayers".} =
  self.allPlayersAreSleeping = false
  let level {.cursor.} = self
  self.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if player.isSleeping():
      player.stopSleepInBed(false, false)
      if int32(level.levelData.getGameDifficulty()) == 0:
        player.getMutableAttribute(SharedAttributes.HEALTH).resetToMaxValue()
        player.unkcf4 = 0x14
        player.sendDirtyMobData()
    true)
  for dim in self.dimensions.values:
    dim.getWeather().stop()

proc stopWeather(self: ServerLevel) {.impl: "serverlevel_stopWeather".} =
  for dim in self.dimensions.values:
    dim.getWeather().stop()

proc allPlayersSleeping(self: ServerLevel): bool {.impl: "serverlevel_allPlayersSleeping".} =
  if not self.allPlayersAreSleeping:
    return false
  if self.isClientSide():
    return false
  let awake = self.findPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if player.getDimension().isNaturalDimension():
      return not player.isSleepingLongEnough()
    false)
  awake.isNil

proc tick(self: ServerLevel) {.impl: "serverlevel_tick".} =
  Level_tick(self)
  for dim in self.dimensions.values:
    dim.tickRedstone()
  self.getVillages().tick()
  if self.allPlayersSleeping():
    if self.getGameRules().getBool(GameRules.DO_DAYLIGHT_CYCLE):
      let t = self.getTime()
      self.setTime(((t +% 24000) div 24000) *% 24000)
      self.getPacketSender().send(SetTimePacket(unk4: 2, unk8: 1, time: self.getTime()))
    self.awakenAllPlayers()

proc setCommandsEnabled(self: ServerLevel, enabled: bool) {.impl: "serverlevel_setCommandsEnabled".} =
  if self.levelData.hasCommandsEnabled() != enabled:
    Level_setCommandsEnabled(self, enabled)
    self.getPacketSender().send(SetCommandsEnabledPacket(unk4: 2, unk8: 1, enabled: enabled))

proc getClientResourcePackManager(self: ServerLevel): ResourcePackManager {.impl: "serverlevel_getClientResourcePackManager".} =
  self.clientResourcePackManager

proc getServerResourcePackManager(self: ServerLevel): ResourcePackManager {.impl: "serverlevel_getServerResourcePackManager".} =
  self.serverResourcePackManager

proc getTradeTables(self: ServerLevel): ptr TradeTables {.impl: "serverlevel_getTradeTables".} =
  addr self.tradeTables

proc getCommands(self: ServerLevel): ptr MinecraftCommands {.impl: "serverlevel_getCommands".} =
  self.commands

proc setDifficulty(self: ServerLevel, difficulty: Difficulty) {.impl: "serverlevel_setDifficulty".} =
  if int32(self.levelData.getGameDifficulty()) != int32(difficulty):
    self.getPacketSender().send(SetDifficultyPacket(unk4: 2, unk8: 1, difficulty: cast[uint32](int32(difficulty))))
  Level_setDifficulty(self, difficulty)

proc destruct(self: ServerLevel) {.impl: "serverlevel_destruct".} =
  self.tradeTables = default(typeof(self.tradeTables))
  Level_destruct(self)
