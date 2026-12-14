import api
import game/worldgen/worldgentypes

proc getYPositionForFeature(T: typedesc[EndCityStart], chunkPos: ChunkPos, dimension: Dimension, source: TheEndRandomLevelSource): int32 {.impl: "endcitystart_getYPositionForFeature".} =
  let chunk = newLevelChunk(dimension, chunkPos, false)
  var buffer = newSeq[uint8](0x8000)
  var vol = initBlockVolume(addr buffer[0], 0x8000, nil, 0, 16, 128, 16)
  source.prepareHeights(vol, chunkPos.x, chunkPos.z)
  chunk.setAllBlockIDs(Buffer_span_BlockID(data: vol.blocks, dataEnd: vol.blocksEnd), cast[int16](vol.height))
  var rng: Random
  rng.setSeed(cast[uint32](chunkPos.z *% 0x9e7f71 +% chunkPos.x))
  let turn = (rng.genrand_int32() and 3) - 1
  var farZ = 0xc'u8
  var farX = 0xc'u8
  if (turn and 0xffff) < 3:
    let shift = (turn shl 3) and 0x1f
    farZ = uint8((0x2020c'u32 shr shift) and 0xff)
    farX = uint8((0xc0202'u32 shr shift) and 0xff)
  let y = cast[int16](dimension.height) -% 1
  template top(cx, cz: uint8): int32 =
    int32(cast[int16](uint16(chunk.getAboveTopSolidBlock(ChunkBlockPos(x: cx, z: cz, y: y), dimension.showSky(), false, false) and 0xffff)))
  let h0 = top(7, 7)
  let h1 = top(7, farZ)
  let h2 = top(farX, 7)
  let h3 = top(farX, farZ)
  let a = if h0 <= h1: h0 else: h1
  let b = if h2 <= h3: h2 else: h3
  if a <= b: a else: b

proc construct(self: EndCityStart) {.impl: "endcitystart_construct".} =
  discard

proc construct(self: EndCityStart, dimension: Dimension, source: TheEndRandomLevelSource, random: var Random, chunkPos: ChunkPos) {.impl: "endcitystart_constructV2".} =
  self.boundingBox = BoundingBox()
  self.chunkX = chunkPos.x
  self.chunkZ = chunkPos.z
  self.pieces = @[]
  self.create(dimension, source, random, chunkPos)

proc create(self: EndCityStart, dimension: Dimension, source: TheEndRandomLevelSource, random: var Random, chunkPos: ChunkPos) {.impl: "endcitystart_create".} =
  var rng: Random
  rng.setSeed(cast[uint32](chunkPos.z *% 0x9e7f71 +% chunkPos.x))
  let rotation = Rotation(rng.genrand_int32() and 3)
  let y = EndCityStart.getYPositionForFeature(chunkPos, dimension, source)
  let valid = y > 0x3b
  if valid:
    let pos = BlockPos(x: (chunkPos.x shl 4) or 8, y: y, z: (chunkPos.z shl 4) or 8)
    EndCityPieces.startHouseTower(dimension.getLevel().getStructureManager()[], pos, rotation, self.pieces, random)
    self.calculateBoundingBox()
  self.valid = valid

proc destruct(self: EndCityStart) {.impl: "endcitystart_destruct".} =
  discard

proc isValid(self: EndCityStart): bool {.impl: "endcitystart_isValid".} =
  self.valid

proc getType(self: EndCityStart): StructureFeatureType {.impl: "endcitystart_getType".} =
  StructureFeatureType(1)
