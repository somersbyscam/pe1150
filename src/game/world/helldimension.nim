import api

func clampWorld(v: float32): float32 =
  let i = ftoi(v)
  let lo = if -0x1e84781 < i: i else: -0x1e84780'i32
  if i < 0x1e84781: float32(lo) else: 31999872.0'f32

proc construct(self: HellDimension, level: Level) {.impl: "helldimension_construct".} =
  let level {.cursor.} = level
  construct(Dimension(self), level, DimensionId.Nether, 128)
  self.seaLevel = 32
  var biomes: ThreadLocal_BiomeSource
  construct(biomes, proc (): BiomeSource {.closure, raises: [].} =
    let seed = level.getSeed()
    newFixedBiomeSource(seed, Biome.hell.id))
  assign(self.biomes, biomes)
  destruct(biomes)

proc destruct(self: HellDimension) {.impl: "helldimension_destruct".} =
  Dimension_destruct(self)

proc init(self: HellDimension) {.impl: "helldimension_init".} =
  Dimension_init(self)
  self.setUltraWarm(true)
  self.setCeiling(true)
  self.defaultBrightness.sky = Brightness.MIN

proc updateLightRamp(self: HellDimension) {.impl: "helldimension_updateLightRamp".} =
  let top = int32(Brightness.MAX.value)
  var i = 0'i32
  while true:
    let f = float32(i) / float32(top)
    self.setBrightnessRamp(uint32(i), (f / ((1.0'f32 - f) * 3.0'f32 + 1.0'f32)) * 0.9'f32 + 0.1'f32)
    if not (i < top):
      break
    inc i

proc isNaturalDimension(self: HellDimension): bool {.impl: "helldimension_isNaturalDimension".} =
  false

proc isValidSpawn(self: HellDimension, x: int32, z: int32): bool {.impl: "helldimension_isValidSpawn".} =
  false

proc showSky(self: HellDimension): bool {.impl: "helldimension_showSky".} =
  false

proc getTimeOfDay(self: HellDimension, time: int32, a: float32): float32 {.impl: "helldimension_getTimeOfDay".} =
  0.5'f32

proc getFogColor(self: HellDimension, a: float32): Color {.impl: "helldimension_getFogColor".} =
  Color(r: 0.2'f32, g: 0.03'f32, b: 0.03'f32, a: 1.0'f32)

proc getFogDistanceScale(self: HellDimension): float32 {.impl: "helldimension_getFogDistanceScale".} =
  0.4'f32

proc isFoggyAt(self: HellDimension, x: int32, z: int32): bool {.impl: "helldimension_isFoggyAt".} =
  true

proc mayRespawn(self: HellDimension): bool {.impl: "helldimension_mayRespawn".} =
  false

proc getName(self: HellDimension): string {.impl: "helldimension_getName".} =
  "Nether"

proc translatePosAcrossDimension(self: HellDimension, pos: Vec3, fromId: DimensionId): Vec3 {.impl: "helldimension_translatePosAcrossDimension".} =
  result = pos
  if ord(fromId) == 0:
    result.x = result.x * 0.125'f32
    result.z = 0.125'f32 * result.z
  result.x = clampWorld(result.x)
  result.z = clampWorld(result.z)
