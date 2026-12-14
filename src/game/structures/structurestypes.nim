import api
import game/worldgen/worldgentypes

proc asBlock*(b: Block): Block {.inline.} = b
proc asBlock*(r: Raw[4]): Block {.inline.} = nil

template bid*(name: untyped): BlockID =
  asBlock(Block.name).blockId

proc blockAt*(blocks: array[256, Block], id: uint8): Block {.inline.} = blocks[id]
proc blockAt*(blocks: Raw[1024], id: uint8): Block {.inline.} = nil

proc asBiome*(b: Biome): Biome {.inline.} = b
proc asBiome*(r: Raw[4]): Biome {.inline.} = nil

template biomeId*(name: untyped): int32 =
  asBiome(Biome.name).id

proc i32at*[N](a: array[N, int32], i: int): int32 {.inline.} = a[i]
proc i32at*[N: static int](r: Raw[N], i: int): int32 {.inline.} =
  let o = i * 4
  cast[int32](uint32(r[o]) or (uint32(r[o + 1]) shl 8) or (uint32(r[o + 2]) shl 16) or (uint32(r[o + 3]) shl 24))
proc i32at*(v: int32, i: int): int32 {.inline.} = v

proc lo8*[N: static int](r: Raw[N]): uint8 {.inline.} = r[0]
proc lo8*(v: SomeInteger): uint8 {.inline.} = cast[uint8](v and 0xff)

proc potionIdOf*(p: Potion): int32 {.inline.} = p.getPotionId()
proc potionIdOf*(p: ref Potion): int32 {.inline.} = p[].getPotionId()
proc potionIdOf*(p: ptr Potion): int32 {.inline.} = p[].getPotionId()
proc potionIdOf*(r: Raw[8]): int32 {.inline.} = 0

proc makeFullBlock*(id: BlockID, data: uint8 = 0): FullBlock {.inline.} = FullBlock(id: id, data: data)
proc makeFullBlock*(id: uint8, data: uint8 = 0): FullBlock {.inline.} = FullBlock(id: BlockID(value: id), data: data)

const
  airId* = BlockID(value: 0)
  airBlock* = FullBlock(id: BlockID(value: 0), data: 0)

proc setSeed*(r: var Random, seed: uint32) =
  r.seed = seed
  r.mt[0] = seed
  for i in 1 ..< 624:
    r.mt[i] = 1812433253'u32 * (r.mt[i - 1] xor (r.mt[i - 1] shr 30)) + uint32(i)
  r.mti = 624
  r.haveNextNextGaussian = false
  r.nextNextGaussian = 0
  r.initedIdx = 624

proc nextInt*(r: var Random, n: int32): int32 {.inline.} =
  if n == 0: 0'i32 else: cast[int32](r.genrand_int32() mod cast[uint32](n))

proc nextFloat*(r: var Random): float32 {.inline.} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc isInside*(b: BoundingBox, x, y, z: int32): bool {.inline.} =
  x >= b.x0 and x <= b.x1 and z >= b.z0 and z <= b.z1 and y >= b.y0 and y <= b.y1

proc intersects*(a, b: BoundingBox): bool {.inline.} =
  b.x0 <= a.x1 and a.x0 <= b.x1 and b.z0 <= a.z1 and a.z0 <= b.z1 and b.y0 <= a.y1 and a.y0 <= b.y1

proc readInt*(c: TagMemoryChunk, i: int): int32 =
  let o = i * 4
  if o + 4 <= c.data.len:
    result = cast[int32](uint32(c.data[o].uint8) or (uint32(c.data[o + 1].uint8) shl 8) or
      (uint32(c.data[o + 2].uint8) shl 16) or (uint32(c.data[o + 3].uint8) shl 24))

proc localBiomeSource*(dimension: Dimension): BiomeSource =
  dimension.getBiomes()[].getLocal()

proc villageGround*(self: VillagePiece, region: BlockSource, box: BoundingBox, yOffset: int32): bool =
  if self.horizPos < 0:
    let h = self.getAverageGroundHeight(region, box)
    self.horizPos = h
    if h < 0:
      return false
    self.boundingBox.y0 = (h - self.boundingBox.y1) + yOffset + self.boundingBox.y0
    self.boundingBox.y1 = h + yOffset
  true

proc gridChunk*(chunkPos: ChunkPos, spacing: int32, minSeparation: int32, random: var Random, biomeSource: BiomeSource, salt: int32, outX: var int32, outZ: var int32) =
  var ax = chunkPos.x
  if ax < 0:
    ax = (ax +% 1) -% spacing
  var az = (chunkPos.z +% 1) -% spacing
  if chunkPos.z >= 0:
    az = chunkPos.z
  StructureFeature.setRandomSeedFor(random, ax div spacing, az div spacing, salt, biomeSource)
  let n = spacing - minSeparation
  var fx = (ax div spacing) *% spacing
  var r1 = 0'u32
  var r2 = 0'u32
  var z1 = 0'u32
  var z2 = 0'u32
  if n != 0:
    r1 = random.genrand_int32() mod cast[uint32](n)
    r2 = random.genrand_int32() mod cast[uint32](n)
    z1 = random.genrand_int32() mod cast[uint32](n)
    z2 = random.genrand_int32() mod cast[uint32](n)
  outX = cast[int32](r2 + r1) div 2 +% fx
  outZ = cast[int32](z2 + z1) div 2 +% spacing *% (az div spacing)

proc deterministicRandomShuffle*[T](items: var seq[T], random: var Random) =
  if items.len == 0:
    return
  var n = uint32(items.len - 1)
  while n != 0:
    let j = random.genrand_int32() mod n
    swap(items[int(j)], items[int(n)])
    dec n
