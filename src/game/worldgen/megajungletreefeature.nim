import api
import game/worldgen/worldgentypes

proc construct(self: MegaJungleTreeFeature, placer: Entity, baseHeight: int32, heightInterval: int32, trunkType: int32, leafType: int32) {.impl: "megajungletreefeature_construct".} =
  construct(MegaTreeFeature(self), placer, baseHeight, heightInterval, trunkType, leafType)

proc place(self: MegaJungleTreeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "megajungletreefeature_place".} =
  let h = self.calcTreeHeigth(random)
  if not self.prepareTree(region, pos, h):
    return false
  self.placeDoubleTrunkLeaves(region, BlockPos(x: pos.x, y: pos.y - 2 + h, z: pos.z), 5)
  self.placeDoubleTrunkLeaves(region, BlockPos(x: pos.x, y: pos.y - 1 + h, z: pos.z), 4)
  self.placeDoubleTrunkLeaves(region, BlockPos(x: pos.x, y: pos.y + h, z: pos.z), 3)
  var by = (h - 2 + pos.y) - cast[int32](random.genrand_int32() and 3)
  let log = FullBlock(id: Block.mLog.blockId, data: cast[uint8](MegaTreeFeature(self).getTrunkType()))
  while pos.y + h div 2 < by:
    let a = random.nextFloat() * (Math.PI + Math.PI) * Math.mSinScale
    let c = Math.mSin[int(cast[uint32](ftoi(a + 16384.0'f32)) and 0xffff'u32)]
    let s = Math.mSin[int(cast[uint32](ftoi(a)) and 0xffff'u32)]
    var bx = 0'i32
    var bz = 0'i32
    for i in 0'i32 ..< 5:
      bx = ftoi(c * float32(i) + 1.5'f32) + pos.x
      bz = ftoi(float32(i) * s + 1.5'f32) + pos.z
      discard self.setBlockAndData(region, BlockPos(x: bx, y: i div 2 + by - 3, z: bz), log)
    let r2 = random.genrand_int32()
    var ly = (by - 1) - cast[int32](r2 and 1)
    var rad = cast[int32]((r2 and 1) or 2)
    while rad != 0:
      self.placeSingleTrunkLeaves(region, BlockPos(x: bx, y: ly, z: bz), rad)
      ly = ly + 1
      rad = rad - 1
    by = (by - 2) - cast[int32](random.genrand_int32() and 3)
  let east = rawInt(VineBlock.VINE_EAST)
  let west = rawInt(VineBlock.VINE_WEST)
  let south = rawInt(VineBlock.VINE_SOUTH)
  let north = rawInt(VineBlock.VINE_NORTH)
  for i in 0'i32 ..< h:
    let y = pos.y + i
    self.placeVines(region, BlockPos(x: pos.x, y: y, z: pos.z), random, i, east, south)
    if i < h - 1:
      self.placeVines(region, BlockPos(x: pos.x + 1, y: y, z: pos.z), random, i, west, south)
      self.placeVines(region, BlockPos(x: pos.x + 1, y: y, z: pos.z + 1), random, i, west, north)
      self.placeVines(region, BlockPos(x: pos.x, y: y, z: pos.z + 1), random, i, east, north)
  true

proc createCrown(self: MegaJungleTreeFeature, region: BlockSource, pos: BlockPos, a2: int32) {.impl: "megajungletreefeature_createCrown".} =
  self.placeDoubleTrunkLeaves(region, BlockPos(x: pos.x, y: pos.y - 2, z: pos.z), a2 + 3)
  self.placeDoubleTrunkLeaves(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), a2 + 2)
  self.placeDoubleTrunkLeaves(region, BlockPos(x: pos.x, y: pos.y, z: pos.z), a2 + 1)

proc placeVines(self: MegaJungleTreeFeature, region: BlockSource, pos: BlockPos, random: var Random, a3: int32, a4: int32, a5: int32) {.impl: "megajungletreefeature_placeVines".} =
  if not self.isFree(region.getMaterial(pos)):
    return
  discard self.setBlockAndData(region, pos, FullBlock(id: Block.mLog.blockId, data: cast[uint8](MegaTreeFeature(self).getTrunkType())))
  if 0 < a3:
    let side = BlockPos(x: pos.x + (if rawInt(VineBlock.VINE_EAST) != a4: 1'i32 else: -1'i32), y: pos.y, z: pos.z)
    let front = BlockPos(x: pos.x, y: pos.y, z: pos.z + (if rawInt(VineBlock.VINE_NORTH) != a5: -1'i32 else: 1'i32))
    if random.genrand_int32() mod 3 != 0 and region.isEmptyBlock(side):
      discard self.setBlockAndData(region, side, FullBlock(id: Block.mVine.blockId, data: cast[uint8](a4 and 0xff)))
    if random.genrand_int32() mod 3 != 0 and region.isEmptyBlock(front):
      discard self.setBlockAndData(region, front, FullBlock(id: Block.mVine.blockId, data: cast[uint8](a5 and 0xff)))

proc placeVine(self: MegaJungleTreeFeature, region: BlockSource, pos: BlockPos, random: var Random, a3: int32) {.impl: "megajungletreefeature_placeVine".} =
  if random.genrand_int32() mod 3 != 0 and region.isEmptyBlock(pos):
    discard self.setBlockAndData(region, pos, FullBlock(id: Block.mVine.blockId, data: cast[uint8](a3 and 0xff)))

proc destruct(self: MegaJungleTreeFeature) {.impl: "megajungletreefeature_destruct".} =
  discard
