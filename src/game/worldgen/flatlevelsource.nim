import api
import game/components/componentstypes
import core/util/jsontext
import game/worldgen/worldgentypes

proc construct(self: FlatLevelSource, dimension: Dimension, layers: string) {.impl: "flatlevelsource_construct".} =
  construct(ChunkSource(self), dimension, 16)
  self.prototype = @[]
  self.noise = initPerlinSimplexNoise(0x15cf0'u32, 5)
  let storage = self.level.getLevelStorage()
  var stored = storage.loadData("game_flatworldlayers")
  if stored.len == 0:
    stored = layers
  let height = int(dimension.height)
  var root = jsonNull()
  var reader = initJsonReader()
  if not reader.parse(stored, root, true):
    stored = layers
    discard reader.parse(stored, root, true)
  var column: seq[uint8]
  for value in root:
    if column.len >= height:
      break
    column.add cast[uint8](value.asInt(0) and 0xff)
  self.level.getLevelStorage().saveData("game_flatworldlayers", stored)
  self.prototype.setLen(height * 0x100)
  for col in 0 ..< 0x100:
    for y in 0 ..< column.len:
      self.prototype[col * height + y] = BlockID(value: column[y])

proc requestChunk(self: FlatLevelSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "flatlevelsource_requestChunk".} =
  if int32(mode) != 0:
    return newLevelChunk(self.dimension, pos, false)
  nil

proc loadChunk(self: FlatLevelSource, chunk: LevelChunk, forceImmediateReplacementDataLoad: bool) {.impl: "flatlevelsource_loadChunk".} =
  var span: Buffer_span_BlockID
  if self.prototype.len != 0:
    span.data = cast[ptr uint8](addr self.prototype[0])
    span.dataEnd = cast[ptr uint8](cast[uint](span.data) + uint(self.prototype.len))
  chunk.setAllBlockIDs(span, self.getDimension().height)
  chunk.recomputeHeightMap(false)
  if chunk.getGenerator() == nil:
    chunk.setGenerator(self)
  for x in 0'u8 ..< 16'u8:
    for z in 0'u8 ..< 16'u8:
      chunk.setBiome(Biome.plains, ChunkBlockPos(x: x, z: z, y: 0))
  chunk.setSaved()
  discard chunk.changeState(ChunkState(1), ChunkState(2))

proc postProcess(self: FlatLevelSource, view: ChunkViewSource): bool {.impl: "flatlevelsource_postProcess".} =
  true

proc getStructureTag(self: FlatLevelSource): CompoundTag {.impl: "flatlevelsource_getStructureTag".} =
  newCompoundTag()

proc readStructureTag(self: FlatLevelSource, tag: CompoundTag) {.impl: "flatlevelsource_readStructureTag".} =
  discard

proc destruct(self: FlatLevelSource) {.impl: "flatlevelsource_destruct".} =
  discard
