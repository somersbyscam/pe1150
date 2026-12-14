import api
import worldcorehelpers

func clampWorld(v: float32): float32 =
  let i = ftoi(v)
  let lo = if -0x1e84781 < i: i else: -0x1e84780'i32
  if i < 0x1e84781: float32(lo) else: 31999872.0'f32

proc construct(self: NormalDimension, level: Level) {.impl: "normaldimension_construct".} =
  let level {.cursor.} = level
  let height = if int32(level.getLevelData().getGenerator()) == 0: 0x80'i16 else: 0x100'i16
  construct(Dimension(self), level, DimensionId.Overworld, height)
  self.hasSkylight = true
  self.defaultBrightness.sky = Brightness.MAX
  self.seaLevel = 0x3f
  var biomes: ThreadLocal_BiomeSource
  construct(biomes, proc (): BiomeSource {.closure, raises: [].} =
    let seed = level.getSeed()
    newBiomeSource(seed, level.getLevelData().getGenerator()))
  assign(self.biomes, biomes)
  destruct(biomes)

proc destruct(self: NormalDimension) {.impl: "normaldimension_destruct".} =
  Dimension_destruct(self)

proc init(self: NormalDimension) {.impl: "normaldimension_init".} =
  Dimension_init(self)

proc getName(self: NormalDimension): string {.impl: "normaldimension_getName".} =
  "Overworld"

proc translatePosAcrossDimension(self: NormalDimension, pos: Vec3, fromId: DimensionId): Vec3 {.impl: "normaldimension_translatePosAcrossDimension".} =
  result = pos
  if ord(fromId) == 1:
    result.x = result.x * 8.0'f32
    result.z = 8.0'f32 * result.z
  elif ord(fromId) == 2:
    result = v3(self.level.getSharedSpawnPos())
  result.x = clampWorld(result.x)
  result.z = clampWorld(result.z)
