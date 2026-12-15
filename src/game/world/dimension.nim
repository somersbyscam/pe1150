import gamemath
import api
import worldcorehelpers

const dimensionNames = ["Overworld", "Nether", "TheEnd", "Undefined"]

method load*(self: DimensionSavedData, tag: CompoundTag) =
  self.owner.load(tag)

method save*(self: DimensionSavedData, tag: CompoundTag) =
  self.owner.save(tag)

proc tableCos(x: float32): float32 =
  Math.mSin[ftoi(x * Math.mSinScale + 16384.0'f32) and 0xffff]

proc daylight(self: Dimension, a: float32): float32 =
  let tod = self.getTimeOfDay(self.level.getTime(), a)
  let c = tableCos((Math.PI + Math.PI) * tod)
  let v = 0.5'f32 - (c + c)
  var b = 0.0'f32
  b = maxss(0.0'f32, v)
  b = minss(b, 1.0'f32)
  b = 1.0'f32 - b
  let fog = self.weather.getFogLevel() * -0.38125'f32
  let rain = self.weather.getRainLevel(a) * 0.3125'f32
  let lightning = self.weather.getLightningLevel(a)
  b = (1.0'f32 - 0.3125'f32 * lightning) * (fog + 1.0'f32) * b * (1.0'f32 - rain)
  if self.withers.len != 0:
    b = b * 0.6875'f32
  b

proc construct(self: Dimension, level: Level, id: DimensionId, height: int16) {.impl: "dimension_construct".} =
  let name = dimensionNames[int(ord(id))]
  self.savedData = DimensionSavedData(owner: self, id: name)
  self.level = level
  self.blockSource = nil
  self.defaultBrightness = BrightnessPair(sky: Brightness.MAX, blk: Brightness.MIN)
  self.id = id
  self.ultraWarm = false
  self.ceiling = false
  self.hasSkylight = false
  self.skyDarken = Brightness.MIN.value
  self.height = height
  self.chunkSource = nil
  self.taskGroup = nil
  self.seasons = nil
  self.weather = nil
  self.circuitSystem = create(CircuitSystem)
  construct(self.circuitSystem[])
  self.circuitTickRate = 2
  self.circuitTickCount = 2
  self.entityIdMap = initHashMap[EntityUniqueID, Unowned[Entity]](10)
  self.limboEntities = initHashMap[ChunkPos, seq[CompoundTag]](10)
  self.lightingManager = nil
  self.taskGroup = newTaskGroup(WorkerPool.ASYNC[], "A dimension task group")
  self.level.addListener(self)
  if ord(id) != 2:
    if not self.level.savedDataStorage.load(self.savedData, name):
      self.level.savedDataStorage.set(name, self.savedData)
  self.weather = newWeather(self)
  self.seasons = create(Seasons)
  construct(self.seasons[], self)
  for i in 0 ..< 5:
    self.surfacePopCap[i] = 0
    self.undergroundPopCap[i] = 0
  self.surfacePopCap[MobSpawnInfo.categoryID(EntityType(0x1300))] = 10.0'f32
  self.surfacePopCap[MobSpawnInfo.categoryID(EntityType(0x2300))] = 20.0'f32
  self.surfacePopCap[MobSpawnInfo.categoryID(EntityType(0xb00))] = 20.0'f32
  self.surfacePopCap[MobSpawnInfo.categoryID(EntityType(0x8100))] = 0.0'f32
  self.undergroundPopCap[MobSpawnInfo.categoryID(EntityType(0x1300))] = 0.0'f32
  self.undergroundPopCap[MobSpawnInfo.categoryID(EntityType(0x2300))] = 0.0'f32
  self.undergroundPopCap[MobSpawnInfo.categoryID(EntityType(0xb00))] = 30.0'f32
  self.undergroundPopCap[MobSpawnInfo.categoryID(EntityType(0x8100))] = 12.0'f32
  self.savedData.dirty = true

proc destruct(self: Dimension) {.impl: "dimension_destruct".} =
  self.level.removeListener(self)
  if not self.lightingManager.isNil:
    destruct(self.lightingManager[])
    dealloc(self.lightingManager)
  self.lightingManager = nil
  self.withers.clear()
  self.limboEntities.clear()
  self.entityIdMap.clear()
  if not self.circuitSystem.isNil:
    reset(self.circuitSystem[])
    dealloc(self.circuitSystem)
  self.circuitSystem = nil
  if not self.seasons.isNil:
    reset(self.seasons[])
    dealloc(self.seasons)
  self.seasons = nil
  if not self.weather.isNil:
    self.weather.destruct()
  self.weather = nil
  if not self.chunkSource.isNil:
    self.chunkSource.destruct()
  self.chunkSource = nil
  if not self.taskGroup.isNil:
    self.taskGroup.destruct()
  self.taskGroup = nil
  if not self.blockSource.isNil:
    self.blockSource.destruct()
  self.blockSource = nil
  destruct(self.biomes)

proc createNew(T: typedesc[Dimension], id: DimensionId, level: Level): Dimension {.impl: "dimension_createNew".} =
  case ord(id)
  of 0: newNormalDimension(level)
  of 2: newTheEndDimension(level)
  of 1: newHellDimension(level)
  else: nil

proc init(self: Dimension) {.impl: "dimension_init".} =
  if not self.level.clientSide:
    var kind = GeneratorType(3)
    if ord(self.id) == 2:
      kind = GeneratorType(4)
    elif ord(self.id) != 1:
      kind = self.level.getLevelData().getGenerator()
    let storage = self.level.getLevelStorage()
    let generator = self.createGenerator(kind)
    let chunkStorage = storage.createChunkStorage(generator, self.level.getLevelData().getStorageVersion())
    self.chunkSource = newMainChunkSource(chunkStorage)
  else:
    self.chunkSource = newNetworkChunkSource(self)
  if int32(self.level.getLevelData().getGenerator()) == 0:
    let center = self.level.getLevelData().getWorldCenter()
    self.chunkSource = newWorldLimitChunkSource(self.chunkSource, center)
  self.blockSource = newBlockSource(self.level, self, self.chunkSource, true, false)
  if not self.lightingManager.isNil:
    destruct(self.lightingManager[])
    dealloc(self.lightingManager)
  self.lightingManager = create(RuntimeLightingManager)
  construct(self.lightingManager[], self)
  self.updateLightRamp()

proc createGenerator(self: Dimension, kind: GeneratorType): ChunkSource {.impl: "dimension_createGenerator".} =
  case int32(kind)
  of 0: newRandomLevelSource(self, self.level.getSeed(), true)
  of 1: newRandomLevelSource(self, self.level.getSeed(), false)
  of 2:
    newFlatLevelSource(self, FlatLevelSource.DEFAULT_LAYERS)
  of 3: newHellRandomLevelSource(self, self.level.getSeed())
  of 4: newTheEndRandomLevelSource(self, self.level.getSeed())
  else: nil

proc isRedstoneTick(self: Dimension): bool {.impl: "dimension_isRedstoneTick".} =
  self.circuitTickRate <= self.circuitTickCount

proc addWither(self: Dimension, id: EntityUniqueID) {.impl: "dimension_addWither".} =
  self.withers.incl id

proc removeWither(self: Dimension, id: EntityUniqueID) {.impl: "dimension_removeWither".} =
  self.withers.excl id

proc getPopCap(self: Dimension, category: int32, surface: bool): float32 {.impl: "dimension_getPopCap".} =
  if surface: self.surfacePopCap[category] else: self.undergroundPopCap[category]

proc addBlockToLighting(self: Dimension, pos: BlockPos) {.impl: "dimension_addBlockToLighting".} =
  if not self.lightingManager.isNil:
    self.lightingManager[].addBlockToLighting(pos)

proc tickRedstone(self: Dimension) {.impl: "dimension_tickRedstone".} =
  var n = self.circuitTickCount
  if self.circuitTickRate <= n:
    self.circuitSystem[].evaluate(self.blockSource)
    self.circuitTickCount = 0
    n = 0
  self.circuitTickCount = n + 1

proc tick(self: Dimension) {.impl: "dimension_tick".} =
  self.weather.tick()
  self.seasons[].tick()
  let b = self.daylight(1.0'f32)
  let darken = cast[uint8](cast[uint32](ftoi((1.0'f32 - b) * 11.0'f32)) and 0xff)
  if darken != self.skyDarken:
    self.skyDarken = darken

proc getOldSkyDarken(self: Dimension, a: float32): Brightness {.impl: "dimension_getOldSkyDarken".} =
  let b = self.daylight(a)
  mkBr(cast[uint8](ftoi((1.0'f32 - b) * 11.0'f32) and 0xff))

proc updateLightRamp(self: Dimension) {.impl: "dimension_updateLightRamp".} =
  let top = int32(Brightness.MAX.value)
  var i = 0'i32
  while true:
    let f = float32(i) / float32(top)
    var v = f / ((1.0'f32 - f) * 3.0'f32 + 1.0'f32)
    let over = 1.0'f32 < v
    v = maxss(v, 0.0'f32)
    self.brightnessRamp[i] = if over: 1.0'f32 else: v
    if not (i < top):
      break
    inc i

proc isNaturalDimension(self: Dimension): bool {.impl: "dimension_isNaturalDimension".} =
  true

proc isValidSpawn(self: Dimension, x: int32, z: int32): bool {.impl: "dimension_isValidSpawn".} =
  false

proc getFogColor(self: Dimension, a: float32): Color {.impl: "dimension_getFogColor".} =
  Color(r: 0.630353'f32 * a + 0.040235296'f32, g: 0.7741177'f32 * a + 0.049411766'f32,
    b: a * 0.91'f32 + 0.09'f32, a: 1.0'f32)

proc getFogDistanceScale(self: Dimension): float32 {.impl: "dimension_getFogDistanceScale".} =
  1.0'f32

proc isFoggyAt(self: Dimension, x: int32, z: int32): bool {.impl: "dimension_isFoggyAt".} =
  false

proc getCloudHeight(self: Dimension): float32 {.impl: "dimension_getCloudHeight".} =
  128.0'f32

proc getBiomes(self: Dimension): ptr ThreadLocal_BiomeSource {.impl: "dimension_getBiomes".} =
  addr self.biomes

proc getDefaultBiome(self: Dimension): int32 {.impl: "dimension_getDefaultBiome".} =
  0

proc mayRespawn(self: Dimension): bool {.impl: "dimension_mayRespawn".} =
  true

proc hasGround(self: Dimension): bool {.impl: "dimension_hasGround".} =
  true

proc getSpawnPos(self: Dimension): BlockPos {.impl: "dimension_getSpawnPos".} =
  BlockPos.ZERO

proc getSpawnYPosition(self: Dimension): int32 {.impl: "dimension_getSpawnYPosition".} =
  0

proc hasBedrockFog(self: Dimension): bool {.impl: "dimension_hasBedrockFog".} =
  false

proc getClearColorScale(self: Dimension): float32 {.impl: "dimension_getClearColorScale".} =
  0.03125'f32

proc getSeasons(self: Dimension): ptr Seasons {.impl: "dimension_getSeasons".} =
  self.seasons

proc showSky(self: Dimension): bool {.impl: "dimension_showSky".} =
  true

proc isDay(self: Dimension): bool {.impl: "dimension_isDay".} =
  self.skyDarken < 4

proc getTimeOfDay(self: Dimension, a: float32): float32 {.impl: "dimension_getTimeOfDay".} =
  self.getTimeOfDay(self.level.getTime(), a)

proc getSunAngle(self: Dimension, a: float32): float32 {.impl: "dimension_getSunAngle".} =
  (Math.PI + Math.PI) * self.getTimeOfDay(self.level.getTime(), a)

proc getSunlightDirection(self: Dimension, a: float32): Vec3 {.impl: "dimension_getSunlightDirection".} =
  let angle = (Math.PI + Math.PI) * self.getTimeOfDay(self.level.getTime(), a)
  let s = sin(angle)
  let c = cos(angle)
  Vec3(x: s, y: -c, z: 0.0'f32)

proc getSunIntensity(self: Dimension, a: float32, viewVector: Vec3, minInfluenceAngle: float32): float32 {.impl: "dimension_getSunIntensity".} =
  let weather = self.weather
  let tod = self.getTimeOfDay(self.level.getTime(), a)
  let angle = (Math.PI + Math.PI) * tod
  let s = sin(angle)
  let c = cos(angle)
  var v = ((viewVector.x * s + 1.0'f32) - viewVector.y * c) * 0.5'f32
  var f = 0.0'f32
  if not (c > 0.1'f32):
    if c > -0.0'f32:
      f = c * -10.0'f32 + 1.0'f32
    else:
      f = 1.0'f32
  v = v * f
  let over = 1.0'f32 < v
  let m = if v > minInfluenceAngle: v else: minInfluenceAngle
  let r = ((if over: 1.0'f32 else: m) - minInfluenceAngle) / (1.0'f32 - minInfluenceAngle)
  let fog = weather.getFogLevel()
  r - fog * r

proc getWeather(self: Dimension): Weather {.impl: "dimension_getWeather".} =
  self.weather

proc getMoonPhase(self: Dimension): int32 {.impl: "dimension_getMoonPhase".} =
  (self.level.getTime() div 24000) mod 8

proc getMoonBrightness(self: Dimension): float32 {.impl: "dimension_getMoonBrightness".} =
  Dimension.MOON_BRIGHTNESS_PER_PHASE[(self.level.getTime() div 24000) mod 8]

proc getSkyDarken(self: Dimension, a: float32): float32 {.impl: "dimension_getSkyDarken".} =
  let tod = self.getTimeOfDay(self.level.getTime(), a)
  let c = cos((Math.PI + Math.PI) * tod)
  let v = 0.8'f32 - (c + c)
  var lo = 0.0'f32
  lo = maxss(0.0'f32, v)
  let light = if 1.0'f32 < v: 0.0'f32 else: 1.0'f32 - lo
  let fog = self.weather.getFogLevel() * 0.3125'f32
  let lightning = self.weather.getLightningLevel(a)
  var b = (1.0'f32 - fog) * light * (1.0'f32 - 0.3125'f32 * lightning)
  if self.withers.len != 0:
    b = b * 0.6875'f32
  b * 0.8'f32 + 0.2'f32

proc getSkyDarken(self: Dimension): Brightness {.impl: "dimension_getSkyDarkenV2".} =
  Brightness(value: self.skyDarken)

proc getBrightnessRamp(self: Dimension): ptr array[16, float32] {.impl: "dimension_getBrightnessRamp".} =
  addr self.brightnessRamp

proc setBrightnessRamp(self: Dimension, index: uint32, value: float32) {.impl: "dimension_setBrightnessRamp".} =
  self.brightnessRamp[index] = value

proc getSunriseColor(self: Dimension, a: float32): Color {.impl: "dimension_getSunriseColor".} =
  let tod = self.getTimeOfDay(self.level.getTime(), a)
  result = Color(r: 0.0'f32, g: 0.0'f32, b: 0.0'f32, a: 0.0'f32)
  let pi = Math.PI
  let c = tableCos((pi + pi) * tod)
  if not (-0.4'f32 > c) and not (c > 0.4'f32):
    let f = 1.25'f32 * c + 0.5'f32
    let g = (Math.mSin[ftoi(Math.mSinScale * pi * f) and 0xffff] - 1.0'f32) * 0.99'f32 + 1.0'f32
    result.r = 0.375'f32 * c + 0.85'f32
    result.g = (c * 0.875'f32 + 0.35'f32) * f + 0.2'f32
    result.b = 0.2'f32
    result.a = g * g

proc getSkyColor(self: Dimension, entity: Entity, a: float32): Color {.impl: "dimension_getSkyColor".} =
  let region = entity.getRegion()
  let pos = entity.getInterpolatedPosition(a)
  self.getSkyColor(region, initBlockPos(pos), a)

proc getSkyColor(self: Dimension, region: BlockSource, pos: BlockPos, a: float32): Color {.impl: "dimension_getSkyColorV2".} =
  let tod = self.getTimeOfDay(self.level.getTime(), a)
  let c = tableCos((Math.PI + Math.PI) * tod)
  let v = c + c + 0.5'f32
  let over = 1.0'f32 < v
  let lo = if v > 0.0'f32: v else: 0.0'f32
  let br = if over: 1.0'f32 else: lo
  let biome = region.getBiome(pos)
  let sky = biome.getSkyColor(biome.getTemperature())
  result = Color(r: br * sky.r, g: br * sky.g, b: br * sky.b, a: br * sky.a)
  let weather = self.weather
  let fog = weather.getFogLevel()
  if weather.isRaining() and 0.0'f32 < fog:
    let t = fog * 4.0'f32
    let low = if 0.0'f32 > t: 0.0'f32 else: t
    let k = if 1.0'f32 < t: 1.0'f32 else: low
    let inv = 1.0'f32 - k
    let gray = 0.5'f32 * br * k
    result.r = result.r * inv + gray
    result.g = result.g * inv + gray
    result.b = result.b * inv + gray
    result.a = br * sky.a * inv + k * br
  let lightning = weather.getLightningLevel(a)
  if 0.0'f32 < lightning or self.withers.len != 0:
    let m = if self.withers.len == 0: lightning * -0.75'f32 + 1.0'f32 else: 0.25'f32
    let gray = (0.11'f32 * result.b + 0.3'f32 * result.r + 0.59'f32 * result.g) * 0.2'f32 * (1.0'f32 - m)
    result.r = result.r * m + gray
    result.g = result.g * m + gray
    result.b = result.b * m + gray
  if 0 < weather.getSkyFlashTime():
    var t = float32(weather.getSkyFlashTime()) - a
    t = minss(t, 1.0'f32)
    let k = 0.45'f32 * t
    let inv = 1.0'f32 - k
    let w = t * 0.35999998'f32
    result.r = result.r * inv + w
    result.g = result.g * inv + w
    result.b = inv * result.b + k

proc getCloudColor(self: Dimension, a: float32): Color {.impl: "dimension_getCloudColor".} =
  let tod = self.getTimeOfDay(self.level.getTime(), a)
  let c = tableCos((Math.PI + Math.PI) * tod)
  var v = c + c + 0.5'f32
  v = maxss(v, 0.0'f32)
  v = minss(v, 1.0'f32)
  result = Color.WHITE
  let weather = self.weather
  let rain = weather.getRainLevel(a)
  if rain > 0.0'f32:
    let m = -0.95'f32 * rain + 1.0'f32
    let gray = rain * 0.57'f32 * (0.11'f32 * result.b + 0.3'f32 * result.r + 0.59'f32 * result.g)
    result.r = result.r * m + gray
    result.g = result.g * m + gray
    result.b = m * result.b + gray
  let k = 0.9'f32 * v + 0.1'f32
  result.r = result.r * k
  result.g = k * result.g
  result.b = (v * 0.85'f32 + 0.15'f32) * result.b
  let lightning = weather.getLightningLevel(a)
  if 0.0'f32 < lightning or self.withers.len != 0:
    let m = if self.withers.len == 0: lightning * -0.95'f32 + 1.0'f32 else: 0.05'f32
    let gray = (0.11'f32 * result.b + 0.3'f32 * result.r + 0.59'f32 * result.g) * 0.2'f32 * (1.0'f32 - m)
    result.r = result.r * m + gray
    result.g = result.g * m + gray
    result.b = result.b * m + gray

proc getStarBrightness(self: Dimension, a: float32): float32 {.impl: "dimension_getStarBrightness".} =
  let tod = self.getTimeOfDay(self.level.getTime(), a)
  let c = tableCos((Math.PI + Math.PI) * tod)
  var v = 0.25'f32 - (c + c)
  var clear = self.weather.getRainLevel(a) * -3.0'f32 + 1.0'f32
  let over = 1.0'f32 < clear
  clear = maxss(clear, 0.0'f32)
  v = (if over: 1.0'f32 else: clear) * v
  v = maxss(v, 0.0'f32)
  v = minss(v, 1.0'f32)
  v * v * 0.5'f32

proc getId(self: Dimension): DimensionId {.impl: "dimension_getId".} =
  self.id

proc getLevel(self: Dimension): Level {.impl: "dimension_getLevel".} =
  self.level

proc getLevelConst(self: Dimension): Level {.impl: "dimension_getLevelConst".} =
  self.level

proc getChunkSource(self: Dimension): ChunkSource {.impl: "dimension_getChunkSource".} =
  self.chunkSource

proc getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD(self: Dimension): BlockSource {.impl: "dimension_getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD".} =
  self.blockSource

proc getCircuitSystem(self: Dimension): ptr CircuitSystem {.impl: "dimension_getCircuitSystem".} =
  self.circuitSystem

proc getEntityIdMap(self: Dimension): ptr HashMap[EntityUniqueID, Unowned[Entity]] {.impl: "dimension_getEntityIdMap".} =
  addr self.entityIdMap

proc getEntityIdMapConst(self: Dimension): ptr HashMap[EntityUniqueID, Unowned[Entity]] {.impl: "dimension_getEntityIdMapConst".} =
  addr self.entityIdMap

proc forEachPlayer(self: Dimension, callback: proc (a0: Player): bool {.closure, raises: [].}) {.impl: "dimension_forEachPlayer".} =
  var i = 0
  while i < self.level.activePlayers.len:
    let player = self.level.activePlayers[i]
    if player.getDimensionId() == self.id:
      if not callback(player):
        return
    inc i

proc forEachPlayerConst(self: Dimension, callback: proc (a0: Player): bool {.closure, raises: [].}) {.impl: "dimension_forEachPlayerConst".} =
  var i = 0
  while i < self.level.activePlayers.len:
    let player = self.level.activePlayers[i]
    if player.getDimensionId() == self.id:
      if not callback(player):
        return
    inc i

proc findPlayer(self: Dimension, pred: proc (a0: Player): bool {.closure, raises: [].}): Player {.impl: "dimension_findPlayer".} =
  var i = 0
  while i < self.level.activePlayers.len:
    let player = self.level.activePlayers[i]
    if player.getDimensionId() == self.id:
      if pred(player):
        return player
    inc i
  nil

proc getNearestPlayer(self: Dimension, source: Entity, maxDist: float32): Player {.impl: "dimension_getNearestPlayer".} =
  self.getNearestPlayer(source.pos.x, source.pos.y, source.pos.z, maxDist)

proc getNearestPlayer(self: Dimension, x: float32, y: float32, z: float32, maxDist: float32): Player {.impl: "dimension_getNearestPlayerV2".} =
  let maxDistSq = maxDist * maxDist
  var best = -1.0'f32
  var found: Player = nil
  let pos = Vec3(x: x, y: y, z: z)
  self.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if player.isRemoved():
      return true
    let d = player.distanceToSqr(pos)
    if not (0.0'f32 > maxDist):
      if d >= maxDistSq:
        return true
    if zfNe(best, -1.0'f32):
      if d >= best:
        return true
    best = d
    found = player
    true)
  found

proc getNearestAttackablePlayer(self: Dimension, pos: BlockPos, maxDist: float32, source: Entity): Player {.impl: "dimension_getNearestAttackablePlayer".} =
  var best = -1.0'f32
  var found: Player = nil
  self.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if player.abilities.getBool(Abilities.INVULNERABLE):
      return true
    if not player.isAlive():
      return true
    let d = player.distanceToSqr(v3(pos))
    var reach = maxDist
    if player.isSneaking():
      reach = reach * 0.8'f32
    var useArmor = false
    if player.isInvisible():
      if source.isNil:
        useArmor = true
      elif player.isInvisible():
        if not source.canSeeInvisible():
          useArmor = true
    if useArmor:
      let cover = player.getArmorCoverPercentage()
      let factor = if 0.1'f32 > cover: 0.1'f32 else: cover
      reach = (reach * 0.7'f32) * factor
    if not source.isNil:
      if source.hasCategory(EntityCategory(2)) and player.isHiddenFrom(Mob(source)):
        reach = reach * 0.5'f32
    if d >= reach * reach:
      if maxDist >= 0.0'f32:
        return true
    if zfNe(best, -1.0'f32):
      if d >= best:
        return true
    best = d
    found = player
    true)
  found

proc getNearestAttackablePlayer(self: Dimension, source: Entity, maxDist: float32): Player {.impl: "dimension_getNearestAttackablePlayerV2".} =
  self.getNearestAttackablePlayer(initBlockPos(source.getPos()), maxDist, source)

proc fetchEntity(self: Dimension, id: EntityUniqueID, getRemoved: bool): Entity {.impl: "dimension_fetchEntity".} =
  let entry = self.entityIdMap.getPtr(id)
  if entry != nil:
    let entity {.cursor.} = entry[].get()
    if not entity.isRemoved() or getRemoved: return entity
    return nil
  for handle in self.level.activePlayers:
    let player {.cursor.} = handle.get()
    if player.getDimensionId() != self.id: continue
    if player.isRemoved() and not getRemoved: continue
    if player.getUniqueID().id == id.id: return player

proc translatePosAcrossDimension(self: Dimension, pos: Vec3, fromId: DimensionId): Vec3 {.impl: "dimension_translatePosAcrossDimension".} =
  pos

proc transferEntity(self: Dimension, pos: Vec3, tag: CompoundTag) {.impl: "dimension_transferEntity".} =
  if self.level.clientSide:
    return
  if not self.blockSource.hasChunksAt(initBlockPos(pos), 0x32):
    let cp = initChunkPos(pos)
    if cp notin self.limboEntities:
      self.limboEntities[cp] = @[]
    self.limboEntities.getPtr(cp)[].add tag
    self.savedData.dirty = true
  else:
    let entity = EntityFactory.loadEntity(tag)
    if entity.isNil:
      discard EntityFactory.fixLegacyEntity(self.blockSource, tag)
    else:
      self.completeEntityTransfer(self.blockSource, entity)

proc completeEntityTransfer(self: Dimension, region: BlockSource, entity: Entity) {.impl: "dimension_completeEntityTransfer".} =
  let dim = entity.getDimensionId()
  entity.setRegion(region)
  if ord(dim) == 2:
    var p = entity.getPos()
    let y = region.getAboveTopSolidBlock(initBlockPos(p), false, false)
    p.y = float32(int32(y))
    entity.setPos(p)
  else:
    self.level.getPortalForcer().force(entity)
  discard self.level.addEntity(region, entity)

proc onNewChunkFor(self: Dimension, player: Player, chunk: LevelChunk) {.impl: "dimension_onNewChunkFor".} =
  if not self.level.clientSide and player.getDimensionId() == self.id and player.isRegionValid():
    let region = player.getRegion()
    let pending = self.limboEntities.getPtr(chunk.getPosition())
    if pending.isNil:
      return
    var i = 0
    while i < pending[].len:
      let entity = EntityFactory.loadEntity(pending[][i])
      if not entity.isNil:
        self.completeEntityTransfer(region, entity)
      inc i
    self.limboEntities.del(chunk.getPosition())
    self.savedData.dirty = true

proc load(self: Dimension, tag: CompoundTag) {.impl: "dimension_load".} =
  if self.level.clientSide:
    return
  self.limboEntities.clear()
  let list = tag.getList("LimboEntities")
  if not list.isNil and 0 < list.size():
    var i = 0'i32
    while true:
      let entry = list.get(i)
      if int32(entry.getId()) == 10:
        let ct = CompoundTag(entry)
        let cp = ChunkPos(x: ct.getInt("ChunkX"), z: ct.getInt("ChunkZ"))
        if cp notin self.limboEntities:
          self.limboEntities[cp] = @[]
        let pending = self.limboEntities.getPtr(cp)
        let tags = ct.getList("EntityTagList")
        if not tags.isNil and 0 < tags.size():
          var j = 0'i32
          while true:
            pending[].add CompoundTag(tags.get(j)).clone()
            inc j
            if not (j < tags.size()):
              break
      inc i
      if not (i < list.size()):
        break

proc save(self: Dimension, tag: CompoundTag) {.impl: "dimension_save".} =
  if self.level.clientSide:
    return
  let list = newListTag()
  for cp, pending in self.limboEntities.pairs:
    let ct = newCompoundTag()
    ct.putInt("ChunkX", cp.x)
    ct.putInt("ChunkZ", cp.z)
    let tags = newListTag()
    for t in pending:
      tags.add t.clone()
    ct.put("EntityTagList", tags)
    list.add ct
  tag.put("LimboEntities", list)

proc getTimeOfDay(self: Dimension, time: int32, a: float32): float32 {.impl: "dimension_getTimeOfDayV2".} =
  var f = (float32(time mod 24000) + a) * 4.1666666e-05'f32
  let shifted = -0.25'f32 + f
  f = if shifted < 0.0'f32: f + 0.75'f32 else: shifted
  if 1.0'f32 < f:
    f = -1.0'f32 + f
  ((1.0'f32 - f) + (tableCos(Math.PI * f) + 1.0'f32) * -0.5'f32) * 0.33333334'f32 + f

proc onBlockChanged(self: Dimension, source: BlockSource, pos: BlockPos, blk: FullBlock, old: FullBlock, flags: int32, placer: Entity) {.impl: "dimension_onBlockChanged".} =
  if self.blockSource.getDimensionId() != source.getDimensionId():
    return
  var current = blk
  if current.id.value == 0xff:
    current.id = source.getBlockID(pos)
  if not self.level.isClientSide():
    let packet = UpdateBlockPacket(unk4: 2, unk8: 1, pos: pos, blockId: current.id.value)
    packet.data = current.data
    packet.flags = cast[uint8](flags and 0xff)
    self.sendPacketForPosition(pos, packet, nil)
    if current.id.value != 0 and blockOf(current.id.value).hasBlockEntity():
      let be = source.getBlockEntity(pos)
      if not be.isNil:
        let update = be.getUpdatePacket(source)
        if not update.isNil:
          update.unk8 = 1
          self.sendPacketForPosition(pos, update, nil)

proc sendPacketForPosition(self: Dimension, pos: BlockPos, packet: Packet, ignore: Player) {.impl: "dimension_sendPacketForPosition".} =
  let dim {.cursor.} = self
  self.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if player != ignore and player.isPositionRelevant(dim.id, pos):
      dim.level.packetSender.send(player.clientId, packet)
    true)

proc onLevelDestruction(self: Dimension) {.impl: "dimension_onLevelDestruction".} =
  self.taskGroup.flush()

proc isUltraWarm(self: Dimension): bool {.impl: "dimension_isUltraWarm".} =
  self.ultraWarm

proc setUltraWarm(self: Dimension, value: bool) {.impl: "dimension_setUltraWarm".} =
  self.ultraWarm = value

proc hasCeiling(self: Dimension): bool {.impl: "dimension_hasCeiling".} =
  self.ceiling

proc setCeiling(self: Dimension, value: bool) {.impl: "dimension_setCeiling".} =
  self.ceiling = value

proc onBlockEvent(self: Dimension, source: BlockSource, x: int32, y: int32, z: int32, b0: int32, b1: int32) {.impl: "dimension_onBlockEvent".} =
  if self.blockSource.getDimensionId() == source.getDimensionId() and not self.level.clientSide:
    let packet = BlockEventPacket(unk4: 2, unk8: 1, pos: BlockPos(x: x, y: y, z: z), b0: b0, b1: b1)
    self.sendBroadcast(packet, nil)

proc sendBroadcast(self: Dimension, packet: Packet, ignore: Player) {.impl: "dimension_sendBroadcast".} =
  let dim {.cursor.} = self
  self.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if player != ignore:
      dim.level.packetSender.send(player.clientId, packet)
    true)

proc sendPacketForEntity(self: Dimension, entity: Entity, packet: Packet, ignore: Player) {.impl: "dimension_sendPacketForEntity".} =
  let dim {.cursor.} = self
  self.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if player != ignore and player.isEntityRelevant(entity):
      dim.level.packetSender.send(player.clientId, packet)
    true)
