import api

proc blockPosMin(): BlockPos =
  BlockPos.MIN

proc destruct(self: LevelData) {.impl: "leveldata_destruct".} =
  self.premiumTemplatePackId = ""
  if not self.fixedInventory.isNil:
    self.fixedInventory.destruct()
  self.fixedInventory = nil
  self.loadedFixedInventory = nil
  self.loadedPlayerTag = nil
  self.levelName = ""
  self.gameRules.rules.clear()

proc construct(self: LevelData) {.impl: "leveldata_construct".} =
  self.adventureSettings = AdventureSettings(autoJump: true)
  construct(self.gameRules)
  self.levelName = ""
  self.storageVersion = StorageVersion(5)
  self.networkVersion = 113
  self.currentTick = Tick(t: 0)
  self.seed = 0
  self.spawn = BlockPos(x: 128, y: 64, z: 128)
  self.limitedWorldOrigin = blockPosMin()
  self.time = 0
  self.lastPlayed = 0
  self.loadedPlayerTag = newCompoundTag()
  self.loadedFixedInventory = newCompoundTag()
  self.fixedInventory = newFixedInventoryContainer(nil, 0)
  self.rainLevel = 0
  self.rainTime = 0
  self.lightningLevel = 0
  self.lightningTime = 0
  self.gameVersion = GameVersion.current()
  self.gameType = GameType(0)
  self.difficulty = Difficulty(2)
  self.forceGameType = false
  self.spawnMobs = true
  self.generator = GeneratorType(1)
  self.worldStartCount = -1
  self.achievementsDisabled = false
  self.eduLevel = false
  self.multiplayerGame = true
  self.lanBroadcast = true
  self.xblBroadcast = true
  self.commandsEnabled = false
  self.texturePacksRequired = false
  self.premiumTemplatePackId = ""

proc construct(self: LevelData, settings: LevelSettings, levelName: string, generator: GeneratorType, spawn: BlockPos, achievementsDisabled: bool, eduLevel: bool, rainLevel: float32, lightningLevel: float32) {.impl: "leveldata_constructV2".} =
  self.adventureSettings = AdventureSettings(autoJump: true)
  self.gameRules = settings.getGameRules()
  self.levelName = levelName
  self.storageVersion = StorageVersion(5)
  self.networkVersion = 113
  self.currentTick = Tick(t: 0)
  self.seed = settings.getSeed()
  self.spawn = BlockPos(x: 0x80, y: 0x40, z: 0x80)
  let unset = blockPosMin()
  self.limitedWorldOrigin = unset
  self.time = settings.getTime()
  self.lastPlayed = 0
  self.loadedPlayerTag = newCompoundTag()
  self.loadedFixedInventory = newCompoundTag()
  self.fixedInventory = newFixedInventoryContainer(nil, 0)
  self.rainLevel = rainLevel
  self.rainTime = 0
  self.lightningLevel = lightningLevel
  self.lightningTime = 0
  self.gameVersion = GameVersion.current()
  self.gameType = settings.getGameType()
  self.difficulty = settings.getGameDifficulty()
  self.forceGameType = settings.forceGameType()
  self.spawnMobs = true
  self.generator = generator
  self.worldStartCount = -1
  self.achievementsDisabled = achievementsDisabled
  self.eduLevel = eduLevel
  self.multiplayerGame = settings.isMultiplayerGame()
  self.lanBroadcast = settings.hasLANBroadcast()
  self.xblBroadcast = settings.hasXBLBroadcast()
  self.commandsEnabled = settings.hasCommandsEnabled()
  self.texturePacksRequired = settings.isTexturepacksRequired()
  self.premiumTemplatePackId = ""
  if spawn == unset:
    let found = BiomeSource_getSpawnPosition(newBiomeSource(self.seed, self.generator))
    self.spawn = found
    if self.limitedWorldOrigin == unset:
      self.limitedWorldOrigin = found
  else:
    self.spawn = spawn
    if self.limitedWorldOrigin == unset:
      self.limitedWorldOrigin = spawn
  self.rainTime = 48000
  self.lightningTime = 96000

proc setSpawn(self: LevelData, pos: BlockPos) {.impl: "leveldata_setSpawn".} =
  self.spawn = pos
  if self.limitedWorldOrigin == blockPosMin():
    self.limitedWorldOrigin = pos

proc getSeed(self: LevelData): uint32 {.impl: "leveldata_getSeed".} =
  self.seed

proc construct(self: LevelData, tag: CompoundTag) {.impl: "leveldata_constructV3".} =
  self.adventureSettings = AdventureSettings(autoJump: true)
  construct(self.gameRules)
  self.levelName = ""
  self.currentTick = Tick(t: 0)
  self.spawn = BlockPos(x: 0, y: 0, z: 0)
  self.limitedWorldOrigin = BlockPos(x: 0, y: 0, z: 0)
  self.loadedPlayerTag = newCompoundTag()
  self.loadedFixedInventory = newCompoundTag()
  self.fixedInventory = nil
  construct(self.gameVersion)
  self.premiumTemplatePackId = ""
  self.getTagData(tag)

proc getTagData(self: LevelData, tag: CompoundTag) {.impl: "leveldata_getTagData".} =
  self.seed = cast[uint32](tag.getInt64("RandomSeed") and 0xffffffff'i64)
  self.achievementsDisabled = tag.getBoolean("hasBeenLoadedInCreative")
  self.gameType = GameType(tag.getInt("GameType"))
  self.forceGameType = tag.getBoolean("ForceGameType")
  self.spawn.x = tag.getInt("SpawnX")
  self.spawn.y = tag.getInt("SpawnY")
  self.spawn.z = tag.getInt("SpawnZ")
  self.time = cast[int32](cast[uint32](tag.getInt64("Time") and 0xffffffff'i64))
  self.lastPlayed = cast[int32](cast[uint32](tag.getInt64("LastPlayed") and 0xffffffff'i64))
  self.levelName = tag.getString("LevelName")
  self.storageVersion = StorageVersion(tag.getInt("StorageVersion"))
  self.networkVersion = tag.getInt("NetworkVersion")
  self.generator = GeneratorType(tag.getInt("Generator"))
  self.currentTick = Tick(t: cast[uint64](tag.getInt64("currentTick")))
  if tag.contains("LimitedWorldOriginX"):
    self.limitedWorldOrigin.x = tag.getInt("LimitedWorldOriginX")
    self.limitedWorldOrigin.y = tag.getInt("LimitedWorldOriginY")
    self.limitedWorldOrigin.z = tag.getInt("LimitedWorldOriginZ")
  else:
    self.limitedWorldOrigin = BlockPos(x: 128, y: 64, z: 128)
  self.spawnMobs = if tag.contains("spawnMobs"): tag.getBoolean("spawnMobs") else: true
  if tag.contains("Player", tagCompound):
    discard self.loadedPlayerTag.assign(tag.getCompound("Player").clone())
  self.worldStartCount =
    if tag.contains("worldStartCount"): cast[int32](cast[uint32](tag.getInt64("worldStartCount") and 0xffffffff'i64))
    else: -1
  if tag.contains("rainLevel"):
    self.rainLevel = tag.getFloat("rainLevel")
    self.rainTime = tag.getInt("rainTime")
    self.lightningLevel = tag.getFloat("lightningLevel")
    self.lightningTime = tag.getInt("lightningTime")
  if tag.contains("fixedInventory"):

    discard self.loadedFixedInventory.assign(tag.getCompound("fixedInventory").clone())
    self.loadFixedInventoryData(self.loadedFixedInventory)
  else:

    self.rainLevel = 0
    self.rainTime = 48000
    self.lightningLevel = 0
    self.lightningTime = 96000
  self.eduLevel = tag.getBoolean("eduLevel")
  self.adventureSettings.immutableWorld =
    if tag.contains("immutableWorld"): tag.getBoolean("immutableWorld") else: false
  if tag.contains("prid"):
    self.premiumTemplatePackId = tag.getString("prid")
  self.gameRules.getTagData(tag)
  if tag.contains("DayCycleStopTime"):
    let stop = tag.getInt("DayCycleStopTime")
    if stop >= 0:
      self.time = stop
      discard self.gameRules.setRule(GameRules.DO_DAYLIGHT_CYCLE, false, false)
  if tag.contains("Difficulty"):
    self.difficulty = Difficulty(tag.getInt("Difficulty"))
    if int32(self.difficulty) == 4:
      self.difficulty = Difficulty(2)
  if tag.contains("MultiplayerGame"):
    self.multiplayerGame = tag.getBoolean("MultiplayerGame")
    self.lanBroadcast = tag.getBoolean("LANBroadcast")
    self.xblBroadcast = tag.getBoolean("XBLBroadcast")
  self.commandsEnabled = if tag.contains("commandsEnabled"): tag.getBoolean("commandsEnabled") else: false
  self.texturePacksRequired =
    if tag.contains("texturePacksRequired"): tag.getBoolean("texturePacksRequired") else: false
  var version: GameVersion
  construct(version)
  self.gameVersion = version
  let list = tag.getList("lastOpenedWithVersion")
  if not list.isNil:
    construct(version, list)
    self.gameVersion = version

proc construct(self: LevelData, other: LevelData) {.impl: "leveldata_constructV4".} =
  construct(self.gameRules)
  self.loadedPlayerTag = newCompoundTag()
  self.loadedFixedInventory = newCompoundTag()
  self.fixedInventory = nil
  construct(self.gameVersion)
  discard self.assign(other)

proc assign(self: LevelData, other: LevelData): LevelData {.impl: "leveldata_assign".} =
  self.adventureSettings = other.adventureSettings
  self.gameRules = other.gameRules
  swap(self.levelName, other.levelName)
  self.storageVersion = other.storageVersion
  self.networkVersion = other.networkVersion
  self.currentTick = other.currentTick
  self.seed = other.seed
  self.spawn = other.spawn
  self.limitedWorldOrigin = other.limitedWorldOrigin
  self.time = other.time
  self.lastPlayed = other.lastPlayed
  discard self.loadedPlayerTag.assign(other.loadedPlayerTag)
  discard self.loadedFixedInventory.assign(other.loadedFixedInventory)
  self.loadFixedInventoryData(self.loadedFixedInventory)
  self.rainLevel = other.rainLevel
  self.rainTime = other.rainTime
  self.lightningLevel = other.lightningLevel
  self.lightningTime = other.lightningTime
  self.gameVersion = other.gameVersion
  self.gameType = other.gameType
  self.difficulty = other.difficulty
  self.forceGameType = other.forceGameType
  self.spawnMobs = other.spawnMobs
  self.generator = other.generator
  self.worldStartCount = other.worldStartCount
  self.achievementsDisabled = other.achievementsDisabled
  self.eduLevel = other.eduLevel
  self.multiplayerGame = other.multiplayerGame
  self.lanBroadcast = other.lanBroadcast
  self.xblBroadcast = other.xblBroadcast
  self.commandsEnabled = other.commandsEnabled
  self.texturePacksRequired = other.texturePacksRequired
  self.premiumTemplatePackId = other.premiumTemplatePackId
  self

proc loadFixedInventoryData(self: LevelData, tag: CompoundTag) {.impl: "leveldata_loadFixedInventoryData".} =
  if not self.fixedInventory.isNil:
    let list = tag.getList("fixedInventoryItems")
    if not list.isNil:
      self.fixedInventory.load(list)

proc v1_read(self: LevelData, stream: var RakBitStream, version: StorageVersion) {.impl: "leveldata_v1read".} =
  self.storageVersion = version
  template read32(field: untyped) =
    if RakBitStream.isNetworkOrderInternal():
      discard stream.readBits(cast[ptr uint8](addr field), 0x20, true)
    else:
      var wire: array[4, uint8]
      if stream.readBits(addr wire[0], 0x20, true):
        RakBitStream.reverseBytes(addr wire[0], cast[ptr uint8](addr field), 4)
  read32(self.seed)
  read32(self.spawn.x)
  read32(self.spawn.y)
  read32(self.spawn.z)
  read32(self.time)
  read32(self.lastPlayed)
  var rakString: RakNetRakString
  construct(rakString)
  discard rakString.deserialize(addr stream)

  self.levelName = $cast[cstring](rakString.sharedString.cStr)

  let bits = addr stream
  if bits.readOffset + 1 <= bits.numberOfBitsUsed:
    self.achievementsDisabled = (bits.data[bits.readOffset shr 3] and (0x80'u8 shr (bits.readOffset and 7))) != 0
    bits.readOffset = bits.readOffset + 1
  destruct(rakString)

proc createTag(self: LevelData): CompoundTag {.impl: "leveldata_createTag".} =
  result = newCompoundTag()
  self.setTagData(result)

proc setTagData(self: LevelData, tag: CompoundTag) {.impl: "leveldata_setTagData".} =
  tag.putInt64("RandomSeed", int64(self.seed))
  tag.putInt("GameType", int32(self.gameType))
  tag.putInt("Difficulty", int32(self.difficulty))
  tag.putBoolean("ForceGameType", self.forceGameType)
  tag.putInt("SpawnX", self.spawn.x)
  tag.putInt("SpawnY", self.spawn.y)
  tag.putInt("SpawnZ", self.spawn.z)
  tag.putInt64("Time", int64(self.time))

  tag.putInt64("LastPlayed", int64(libcTime()))
  tag.putString("LevelName", self.levelName)
  tag.putInt("StorageVersion", int32(self.storageVersion))
  tag.putInt("NetworkVersion", self.networkVersion)
  tag.putInt("Platform", 2)
  tag.putBoolean("spawnMobs", self.spawnMobs)
  tag.putInt("Generator", int32(self.generator))
  tag.putInt("LimitedWorldOriginX", self.limitedWorldOrigin.x)
  tag.putInt("LimitedWorldOriginY", self.limitedWorldOrigin.y)
  tag.putInt("LimitedWorldOriginZ", self.limitedWorldOrigin.z)
  tag.putInt64("worldStartCount", int64(cast[uint32](self.worldStartCount)))
  tag.putInt64("currentTick", cast[int64](self.currentTick.t))
  tag.putFloat("rainLevel", self.rainLevel)
  tag.putInt("rainTime", self.rainTime)
  tag.putFloat("lightningLevel", self.lightningLevel)
  tag.putInt("lightningTime", self.lightningTime)
  tag.putBoolean("hasBeenLoadedInCreative", self.achievementsDisabled)
  tag.putBoolean("eduLevel", self.eduLevel)
  tag.putBoolean("immutableWorld", self.adventureSettings.immutableWorld)
  tag.putBoolean("MultiplayerGame", self.multiplayerGame)
  tag.putBoolean("LANBroadcast", self.lanBroadcast)
  tag.putBoolean("XBLBroadcast", self.xblBroadcast)
  tag.putBoolean("commandsEnabled", self.commandsEnabled)
  tag.putBoolean("texturePacksRequired", self.texturePacksRequired)
  tag.put("lastOpenedWithVersion", self.gameVersion.serialize())
  tag.putString("prid", self.premiumTemplatePackId)
  self.gameRules.setTagData(tag)
  if not self.fixedInventory.isNil:
    let inv = newCompoundTag()
    inv.put("fixedInventoryItems", self.fixedInventory.save())
    tag.putCompound("fixedInventory", inv)

proc setGameType(self: LevelData, gameType: GameType) {.impl: "leveldata_setGameType".} =
  self.gameType = gameType

proc getSpawn(self: LevelData): BlockPos {.impl: "leveldata_getSpawn".} =
  self.spawn

proc getTime(self: LevelData): int32 {.impl: "leveldata_getTime".} =
  self.time

proc isAlwaysDay(self: LevelData): bool {.impl: "leveldata_isAlwaysDay".} =
  result = false
  if self.time == 5000:
    result = not self.gameRules.getBool(GameRules.DO_DAYLIGHT_CYCLE)

proc getGameRules(self: LevelData): var GameRules {.impl: "leveldata_getGameRules".} =
  self.gameRules

proc getLoadedPlayerTag(self: LevelData): CompoundTag {.impl: "leveldata_getLoadedPlayerTag".} =
  self.loadedPlayerTag

proc getLoadedFixedInventory(self: LevelData): CompoundTag {.impl: "leveldata_getLoadedFixedInventory".} =
  self.loadedFixedInventory

proc setSeed(self: LevelData, seed: uint32) {.impl: "leveldata_setSeed".} =
  self.seed = seed

proc setTime(self: LevelData, time: int32) {.impl: "leveldata_setTime".} =
  self.time = time

proc clearLoadedPlayerTag(self: LevelData) {.impl: "leveldata_clearLoadedPlayerTag".} =
  discard self.loadedPlayerTag.assign(newCompoundTag())

proc getLevelName(self: LevelData): string {.impl: "leveldata_getLevelName".} =
  self.levelName

proc setLevelName(self: LevelData, name: string) {.impl: "leveldata_setLevelName".} =
  self.levelName = name

proc getGenerator(self: LevelData): GeneratorType {.impl: "leveldata_getGenerator".} =
  self.generator

proc setGenerator(self: LevelData, generator: GeneratorType) {.impl: "leveldata_setGenerator".} =
  self.generator = generator

proc getLastPlayed(self: LevelData): int32 {.impl: "leveldata_getLastPlayed".} =
  self.lastPlayed

proc isLightning(self: LevelData): bool {.impl: "leveldata_isLightning".} =
  not (self.lightningLevel <= 0)

proc getLightningLevel(self: LevelData): float32 {.impl: "leveldata_getLightningLevel".} =
  self.lightningLevel

proc setLightningLevel(self: LevelData, level: float32) {.impl: "leveldata_setLightningLevel".} =
  self.lightningLevel = level

proc getLightningTime(self: LevelData): int32 {.impl: "leveldata_getLightningTime".} =
  self.lightningTime

proc setLightningTime(self: LevelData, time: int32) {.impl: "leveldata_setLightningTime".} =
  self.lightningTime = time

proc isRaining(self: LevelData): bool {.impl: "leveldata_isRaining".} =
  not (self.rainLevel <= 0)

proc getRainLevel(self: LevelData): float32 {.impl: "leveldata_getRainLevel".} =
  self.rainLevel

proc setRainLevel(self: LevelData, level: float32) {.impl: "leveldata_setRainLevel".} =
  self.rainLevel = level

proc getRainTime(self: LevelData): int32 {.impl: "leveldata_getRainTime".} =
  self.rainTime

proc setRainTime(self: LevelData, time: int32) {.impl: "leveldata_setRainTime".} =
  self.rainTime = time

proc getGameType(self: LevelData): GameType {.impl: "leveldata_getGameType".} =
  self.gameType

proc getGameDifficulty(self: LevelData): Difficulty {.impl: "leveldata_getGameDifficulty".} =
  self.difficulty

proc setGameDifficulty(self: LevelData, difficulty: Difficulty) {.impl: "leveldata_setGameDifficulty".} =
  self.difficulty = difficulty

proc getForceGameType(self: LevelData): bool {.impl: "leveldata_getForceGameType".} =
  self.forceGameType

proc setForceGameType(self: LevelData, force: bool) {.impl: "leveldata_setForceGameType".} =
  self.forceGameType = force

proc getSpawnMobs(self: LevelData): bool {.impl: "leveldata_getSpawnMobs".} =
  self.spawnMobs

proc setSpawnMobs(self: LevelData, spawnMobs: bool) {.impl: "leveldata_setSpawnMobs".} =
  self.spawnMobs = spawnMobs

proc hasAchievementsDisabled(self: LevelData): bool {.impl: "leveldata_hasAchievementsDisabled".} =
  self.achievementsDisabled

proc disableAchievements(self: LevelData) {.impl: "leveldata_disableAchievements".} =
  self.achievementsDisabled = true

proc achievementsWillBeDisabledOnLoad(self: LevelData): bool {.impl: "leveldata_achievementsWillBeDisabledOnLoad".} =
  if not self.achievementsDisabled and not self.commandsEnabled:
    int32(self.gameType) == 1
  else:
    true

proc hasCommandsEnabled(self: LevelData): bool {.impl: "leveldata_hasCommandsEnabled".} =
  self.commandsEnabled

proc recordStartUp(self: LevelData) {.impl: "leveldata_recordStartUp".} =
  dec self.worldStartCount

proc getWorldCenter(self: LevelData): BlockPos {.impl: "leveldata_getWorldCenter".} =
  self.limitedWorldOrigin

proc getWorldStartCount(self: LevelData): int32 {.impl: "leveldata_getWorldStartCount".} =
  self.worldStartCount

proc getStorageVersion(self: LevelData): StorageVersion {.impl: "leveldata_getStorageVersion".} =
  self.storageVersion

proc setStorageVersion(self: LevelData, version: StorageVersion) {.impl: "leveldata_setStorageVersion".} =
  self.storageVersion = version

proc getNetworkVersion(self: LevelData): int32 {.impl: "leveldata_getNetworkVersion".} =
  self.networkVersion

proc setNetworkVersion(self: LevelData, version: int32) {.impl: "leveldata_setNetworkVersion".} =
  self.networkVersion = version

proc getPremiumTemplatePackId(self: LevelData): string {.impl: "leveldata_getPremiumTemplatePackId".} =
  self.premiumTemplatePackId

proc setPremiumTemplatePackId(self: LevelData, id: string) {.impl: "leveldata_setPremiumTemplatePackId".} =
  self.premiumTemplatePackId = id

proc getCurrentTick(self: LevelData): Tick {.impl: "leveldata_getCurrentTick".} =
  self.currentTick

proc incrementTick(self: LevelData) {.impl: "leveldata_incrementTick".} =
  self.currentTick = Tick(t: self.currentTick.t + 1)

proc setCurrentTick(self: LevelData, tick: var Tick) {.impl: "leveldata_setCurrentTick".} =
  self.currentTick = tick

proc getAdventureSettings(self: LevelData): var AdventureSettings {.impl: "leveldata_getAdventureSettings".} =
  self.adventureSettings

proc getGameRules2(self: LevelData): var GameRules {.impl: "leveldata_getGameRules2".} =
  self.gameRules

proc isEduLevel(self: LevelData): bool {.impl: "leveldata_isEduLevel".} =
  self.eduLevel

proc setIsEduLevel(self: LevelData, eduLevel: bool) {.impl: "leveldata_setIsEduLevel".} =
  self.eduLevel = eduLevel

proc isMultiplayerGame(self: LevelData): bool {.impl: "leveldata_isMultiplayerGame".} =
  self.multiplayerGame

proc getFixedInventory(self: LevelData): FixedInventoryContainer {.impl: "leveldata_getFixedInventory".} =
  self.fixedInventory

proc getFixedInventory2(self: LevelData): FixedInventoryContainer {.impl: "leveldata_getFixedInventory2".} =
  self.fixedInventory

proc setMultiplayerGame(self: LevelData, multiplayerGame: bool) {.impl: "leveldata_setMultiplayerGame".} =
  self.multiplayerGame = multiplayerGame

proc hasLANBroadcast(self: LevelData): bool {.impl: "leveldata_hasLANBroadcast".} =
  self.lanBroadcast

proc setLANBroadcast(self: LevelData, broadcast: bool) {.impl: "leveldata_setLANBroadcast".} =
  self.lanBroadcast = broadcast

proc hasXBLBroadcast(self: LevelData): bool {.impl: "leveldata_hasXBLBroadcast".} =
  self.xblBroadcast

proc setXBLBroadcast(self: LevelData, broadcast: bool) {.impl: "leveldata_setXBLBroadcast".} =
  self.xblBroadcast = broadcast

proc setCommandsEnabled(self: LevelData, enabled: bool) {.impl: "leveldata_setCommandsEnabled".} =
  self.commandsEnabled = enabled

proc isTexturepacksRequired(self: LevelData): bool {.impl: "leveldata_isTexturepacksRequired".} =
  self.texturePacksRequired

proc setTexturepacksRequired(self: LevelData, required: bool) {.impl: "leveldata_setTexturepacksRequired".} =
  self.texturePacksRequired = required
