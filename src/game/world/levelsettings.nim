import api

proc destruct(self: var LevelSettings) {.impl: "levelsettings_destruct".} =
  discard

proc construct(self: var LevelSettings) {.impl: "levelsettings_construct".} =
  self.seed = 0xffffffff'u32
  self.gameType = GameType(-1)
  self.difficulty = Difficulty(4)
  self.forceGameType = false
  self.generator = GeneratorType(5)
  self.achievementsDisabled = false
  self.dimension = DimensionId(3)
  self.time = 0
  self.eduWorld = false
  self.rainLevel = 0
  self.lightningLevel = 0
  self.multiplayerGame = false
  self.lanBroadcast = false
  self.xblBroadcast = false
  self.commandsEnabled = false
  self.texturepacksRequired = false
  self.overrideSavedSettings = false
  self.generateDocs = false
  self.defaultSpawn = BlockPos()
  self.newWorldBehaviorPackIdentities = @[]
  self.newWorldResourcePackIdentities = @[]
  self.gameRules = initGameRules()

proc construct(self: var LevelSettings, levelData: LevelData, dimension: DimensionId) {.impl: "levelsettings_constructV2".} =
  self.seed = levelData.getSeed()
  self.gameType = levelData.getGameType()
  self.difficulty = levelData.getGameDifficulty()
  self.forceGameType = false
  self.generator = levelData.getGenerator()
  self.achievementsDisabled = levelData.hasAchievementsDisabled()
  self.dimension = dimension
  self.time = levelData.getTime()
  self.eduWorld = levelData.isEduLevel()
  self.rainLevel = levelData.getRainLevel()
  self.lightningLevel = levelData.getLightningLevel()
  self.multiplayerGame = levelData.isMultiplayerGame()
  self.lanBroadcast = levelData.hasLANBroadcast()
  self.xblBroadcast = levelData.hasXBLBroadcast()
  self.commandsEnabled = levelData.hasCommandsEnabled()
  self.texturepacksRequired = levelData.isTexturepacksRequired()
  self.overrideSavedSettings = false
  self.generateDocs = false
  self.defaultSpawn = levelData.getSpawn()
  self.newWorldBehaviorPackIdentities = @[]
  self.newWorldResourcePackIdentities = @[]
  self.gameRules = levelData.getGameRules()

proc construct(self: var LevelSettings, seed: uint32, gameType: GameType, difficulty: Difficulty, dimension: DimensionId, generator: GeneratorType, defaultSpawn: BlockPos, achievementsDisabled: bool, time: int32, eduWorld: bool, rainLevel: float32, lightningLevel: float32, multiplayerGame: bool, lanBroadcast: bool, xblBroadcast: bool, commandsEnabled: bool, texturepacksRequired: bool, gameRules: GameRules) {.impl: "levelsettings_constructV3".} =
  self.seed = seed
  self.gameType = gameType
  self.difficulty = difficulty
  self.forceGameType = false
  self.generator = generator
  self.achievementsDisabled = achievementsDisabled
  self.dimension = dimension
  self.time = time
  self.eduWorld = eduWorld
  self.rainLevel = rainLevel
  self.lightningLevel = lightningLevel
  self.multiplayerGame = multiplayerGame
  self.lanBroadcast = lanBroadcast
  self.xblBroadcast = xblBroadcast
  self.commandsEnabled = commandsEnabled
  self.texturepacksRequired = texturepacksRequired
  self.overrideSavedSettings = false
  self.generateDocs = false
  self.defaultSpawn = defaultSpawn
  self.newWorldBehaviorPackIdentities = @[]
  self.newWorldResourcePackIdentities = @[]
  self.gameRules = gameRules

proc getDefaultSpawn(self: LevelSettings): BlockPos {.impl: "levelsettings_getDefaultSpawn".} =
  self.defaultSpawn

proc getSeed(self: LevelSettings): uint32 {.impl: "levelsettings_getSeed".} =
  self.seed

proc getGameType(self: LevelSettings): GameType {.impl: "levelsettings_getGameType".} =
  self.gameType

proc getDimension(self: LevelSettings): DimensionId {.impl: "levelsettings_getDimension".} =
  self.dimension

proc getGameDifficulty(self: LevelSettings): Difficulty {.impl: "levelsettings_getGameDifficulty".} =
  self.difficulty

proc getTime(self: LevelSettings): int32 {.impl: "levelsettings_getTime".} =
  self.time

proc setForceGameType(self: var LevelSettings, force: bool) {.impl: "levelsettings_setForceGameType".} =
  self.forceGameType = force

proc forceGameType(self: LevelSettings): bool {.impl: "levelsettings_forceGameType".} =
  self.forceGameType

proc hasAchievementsDisabled(self: LevelSettings): bool {.impl: "levelsettings_hasAchievementsDisabled".} =
  self.achievementsDisabled

proc getGenerator(self: LevelSettings): GeneratorType {.impl: "levelsettings_getGenerator".} =
  self.generator

proc getRainLevel(self: LevelSettings): float32 {.impl: "levelsettings_getRainLevel".} =
  self.rainLevel

proc getLightningLevel(self: LevelSettings): float32 {.impl: "levelsettings_getLightningLevel".} =
  self.lightningLevel

proc isEduWorld(self: LevelSettings): bool {.impl: "levelsettings_isEduWorld".} =
  self.eduWorld

proc setIsEduWorld(self: var LevelSettings, eduWorld: bool) {.impl: "levelsettings_setIsEduWorld".} =
  self.eduWorld = eduWorld

proc getGameRules(self: LevelSettings): lent GameRules {.impl: "levelsettings_getGameRules".} =
  self.gameRules

proc isMultiplayerGame(self: LevelSettings): bool {.impl: "levelsettings_isMultiplayerGame".} =
  self.multiplayerGame

proc hasLANBroadcast(self: LevelSettings): bool {.impl: "levelsettings_hasLANBroadcast".} =
  self.lanBroadcast

proc hasXBLBroadcast(self: LevelSettings): bool {.impl: "levelsettings_hasXBLBroadcast".} =
  self.xblBroadcast

proc hasCommandsEnabled(self: LevelSettings): bool {.impl: "levelsettings_hasCommandsEnabled".} =
  self.commandsEnabled

proc isTexturepacksRequired(self: LevelSettings): bool {.impl: "levelsettings_isTexturepacksRequired".} =
  self.texturepacksRequired

proc setOverrideSavedSettings(self: var LevelSettings, override: bool) {.impl: "levelsettings_setOverrideSavedSettings".} =
  self.overrideSavedSettings = override

proc shouldOverrideSavedSettings(self: LevelSettings): bool {.impl: "levelsettings_shouldOverrideSavedSettings".} =
  self.overrideSavedSettings

proc overrideSavedSettings(self: LevelSettings, levelData: LevelData) {.impl: "levelsettings_overrideSavedSettings".} =
  levelData.setGameDifficulty(self.difficulty)
  levelData.setCommandsEnabled(self.commandsEnabled)
  levelData.setTexturepacksRequired(self.texturepacksRequired)

proc achievementsWillBeDisabledOnLoad(self: LevelSettings): bool {.impl: "levelsettings_achievementsWillBeDisabledOnLoad".} =
  self.achievementsDisabled or self.commandsEnabled or int32(self.gameType) == 1

proc setNewWorldBehaviorPackIdentities(self: var LevelSettings, identities: seq[PackIdVersion]) {.impl: "levelsettings_setNewWorldBehaviorPackIdentities".} =
  self.newWorldBehaviorPackIdentities = identities

proc getNewWorldBehaviorPackIdentities(self: LevelSettings): lent seq[PackIdVersion] {.impl: "levelsettings_getNewWorldBehaviorPackIdentities".} =
  self.newWorldBehaviorPackIdentities

proc setNewWorldResourcePackIdentities(self: var LevelSettings, identities: seq[PackIdVersion]) {.impl: "levelsettings_setNewWorldResourcePackIdentities".} =
  self.newWorldResourcePackIdentities = identities

proc getNewWorldResourcePackIdentities(self: LevelSettings): lent seq[PackIdVersion] {.impl: "levelsettings_getNewWorldResourcePackIdentities".} =
  self.newWorldResourcePackIdentities

proc setGenerateDocs(self: var LevelSettings, generate: bool) {.impl: "levelsettings_setGenerateDocs".} =
  self.generateDocs = generate

proc shouldGenerateDocs(self: LevelSettings): bool {.impl: "levelsettings_shouldGenerateDocs".} =
  self.generateDocs

proc validateGameType(T: typedesc[LevelSettings], gameType: GameType): GameType {.impl: "levelsettings_validateGameType".} =
  if cast[uint32](int32(gameType)) < 3: gameType else: GameType(0)

proc validateGameDifficulty(T: typedesc[LevelSettings], difficulty: Difficulty): Difficulty {.impl: "levelsettings_validateGameDifficulty".} =
  if cast[uint32](int32(difficulty)) < 4: difficulty else: Difficulty(2)

proc generatorTypeToString(T: typedesc[LevelSettings], generator: GeneratorType): string {.impl: "levelsettings_generatorTypeToString".} =
  case int32(generator)
  of 0: "Legacy"
  of 1: "Overworld"
  of 2: "Flat"
  of 3: "Nether"
  of 4: "TheEnd"
  else: "Undefined"

proc scanInt(s: string, value: var uint32): bool =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  var neg = false
  if i < s.len and s[i] in {'+', '-'}:
    neg = s[i] == '-'
    inc i
  var acc = 0'u64
  var digits = 0
  var over = false
  while i < s.len and s[i] in {'0' .. '9'}:
    let d = uint64(ord(s[i]) - ord('0'))
    if not over:
      if acc > (0x7fffffffffffffff'u64 - d) div 10:
        over = true
      else:
        acc = acc * 10 + d
    inc i
    inc digits
  if digits == 0:
    return false
  var v: int64
  if over:
    v = if neg: low(int64) else: high(int64)
  else:
    v = if neg: -int64(acc) else: int64(acc)
  value = uint32(cast[uint64](v) and 0xffffffff'u64)
  true

proc parseSeedString(T: typedesc[LevelSettings], seedString: string, defaultSeed: uint32): uint32 {.impl: "levelsettings_parseSeedString".} =
  if seedString.len < 2:
    return defaultSeed
  let trimmed = Util.stringTrim(seedString)
  if trimmed.len == 0:
    return defaultSeed
  var value = 0'u32
  if not scanInt(trimmed, value) or (trimmed != "-1" and value == 0xffffffff'u32):
    value = uint32(Util.hashCode(trimmed))
  value
