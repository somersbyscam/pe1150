import api
import game/worldgen/worldgentypes

proc construct(self: RoofTreeFeature, placer: Entity) {.impl: "rooftreefeature_construct".} =
  construct(TreeFeature(self), placer, 1, 1, false)

proc place(self: RoofTreeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "rooftreefeature_place".} =
  let ra = random.genrand_int32()
  let rb = random.genrand_int32()
  let h = cast[int32]((rb and 1) + 6 + ra mod 3)
  if not self.prepareSpawn(region, pos, h):
    return false
  if not (pos.y < (not h) + int32(region.maxHeight)):
    return false
  let dirt = FullBlock(id: Block.mDirt.blockId, data: 0)
  discard self.placeBlock(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), dirt)
  discard self.placeBlock(region, BlockPos(x: pos.x + 1, y: pos.y - 1, z: pos.z), dirt)
  discard self.placeBlock(region, BlockPos(x: pos.x + 1, y: pos.y - 1, z: pos.z + 1), dirt)
  discard self.placeBlock(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z + 1), dirt)
  let dir = int(random.genrand_int32() and 3)
  let bend = h - cast[int32](random.genrand_int32() and 3)
  var lean = 2 - cast[int32](random.genrand_int32() mod 3)
  var x = pos.x
  var z = pos.z
  let r4 = random.genrand_int32()
  var lastY = 0'i32
  let east = rawInt(VineBlock.VINE_EAST)
  let west = rawInt(VineBlock.VINE_WEST)
  let south = rawInt(VineBlock.VINE_SOUTH)
  let north = rawInt(VineBlock.VINE_NORTH)
  for i in 0'i32 ..< h:
    if bend <= i and 0 < lean:
      x = x + Direction.STEP_X[dir]
      z = z + Direction.STEP_Z[dir]
      lean = lean - 1
    if self.isFree(region.getMaterial(BlockPos(x: x, y: pos.y + i, z: z))):
      let flag = r4 mod 6 == 0

      let bx = pos.x
      let by = pos.y + i
      let bz = pos.z
      self.placeVines(region, BlockPos(x: bx, y: by, z: bz), random, flag, east, south)
      self.placeVines(region, BlockPos(x: bx + 1, y: by, z: bz), random, flag, west, south)
      self.placeVines(region, BlockPos(x: bx + 1, y: by, z: bz + 1), random, flag, west, north)
      self.placeVines(region, BlockPos(x: bx, y: by, z: bz + 1), random, flag, east, north)
      lastY = pos.y + i
  self.placeLeafs(region, BlockPos(x: x, y: lastY, z: z), pos, random)
  true

proc placeVines(self: RoofTreeFeature, region: BlockSource, pos: BlockPos, random: var Random, flag: bool, a4: int32, a5: int32) {.impl: "rooftreefeature_placeVines".} =
  if not self.isFree(region.getMaterial(pos)):
    return
  discard self.setBlockAndData(region, pos, FullBlock(id: Block.mLog2.blockId, data: cast[uint8](self.getTrunkType())))
  if flag:
    let side = BlockPos(x: pos.x + (if rawInt(VineBlock.VINE_EAST) != a4: 1'i32 else: -1'i32), y: pos.y, z: pos.z)
    let front = BlockPos(x: pos.x, y: pos.y, z: pos.z + (if rawInt(VineBlock.VINE_NORTH) != a5: -1'i32 else: 1'i32))
    if random.genrand_int32() mod 7 != 0 and region.isEmptyBlock(side):
      discard self.setBlockAndData(region, side, FullBlock(id: Block.mVine.blockId, data: cast[uint8](a4 and 0xff)))
    if random.genrand_int32() mod 7 != 0 and region.isEmptyBlock(front):
      discard self.setBlockAndData(region, front, FullBlock(id: Block.mVine.blockId, data: cast[uint8](a5 and 0xff)))

proc placeLeafs(self: RoofTreeFeature, region: BlockSource, pos: BlockPos, pos2: BlockPos, random: var Random) {.impl: "rooftreefeature_placeLeafs".} =
  template leaf(lx, ly, lz: int32) =
    self.placeLeafAt(region, BlockPos(x: lx, y: ly, z: lz))
  for i in -2'i32 .. 0'i32:
    for j in -2'i32 .. 0'i32:
      leaf(pos.x + i, pos.y - 1, pos.z + j)
      leaf(pos.x + 1 - i, pos.y - 1, pos.z + j)
      leaf(pos.x + i, pos.y - 1, pos.z + 1 - j)
      leaf(pos.x + 1 - i, pos.y - 1, pos.z + 1 - j)
      if (-2 < i or -1 < j) and (i != -1 or j != -2):
        leaf(pos.x + i, pos.y + 1, pos.z + j)
        leaf(pos.x + 1 - i, pos.y + 1, pos.z + j)
        leaf(pos.x + i, pos.y + 1, pos.z + 1 - j)
        leaf(pos.x + 1 - i, pos.y + 1, pos.z + 1 - j)
  if (random.genrand_int32() and 0x8000000'u32) != 0:
    leaf(pos.x, pos.y + 2, pos.z)
    leaf(pos.x + 1, pos.y + 2, pos.z)
    leaf(pos.x + 1, pos.y + 2, pos.z + 1)
    leaf(pos.x, pos.y + 2, pos.z + 1)
  for i in -3'i32 .. 4'i32:
    for j in -3'i32 .. 4'i32:
      if (i == -3 or i == 4) and (j == -3 or j == 4):
        continue
      if abs(i) < 3 or abs(j) < 3:
        leaf(pos.x + i, pos.y, pos.z + j)
  for i in -1'i32 .. 2'i32:
    for j in -1'i32 .. 2'i32:
      if 1 < (cast[uint32](j) or cast[uint32](i)) and random.genrand_int32() mod 3 == 0:
        let r = random.genrand_int32()
        var k = 2'i32
        while true:
          discard self.placeBlock(region, BlockPos(x: pos2.x + i, y: k - 3 + pos.y, z: pos2.z + j),
            FullBlock(id: Block.mLog2.blockId, data: 1))
          k = k - 1
          if -cast[int32](r mod 3) == k: break
        for dx in -1'i32 .. 1'i32:
          for dz in -1'i32 .. 1'i32:
            leaf(pos.x + i + dx, pos.y, pos.z + j + dz)
        for dx in -2'i32 .. 2'i32:
          for dz in -2'i32 .. 2'i32:
            if abs(dx) != 2 or abs(dz) != 2:
              leaf(pos.x + dx + i, pos.y - 1, pos.z + j + dz)

proc placeVine(self: RoofTreeFeature, region: BlockSource, pos: BlockPos, random: var Random, a3: int32) {.impl: "rooftreefeature_placeVine".} =
  if random.genrand_int32() mod 7 != 0 and region.isEmptyBlock(pos):
    discard self.setBlockAndData(region, pos, FullBlock(id: Block.mVine.blockId, data: cast[uint8](a3 and 0xff)))

proc placeLeafAt(self: RoofTreeFeature, region: BlockSource, pos: BlockPos) {.impl: "rooftreefeature_placeLeafAt".} =
  let mat = region.getMaterial(pos)
  if mat.isType(MaterialType(0)) or mat.isType(MaterialType(0x18)):
    discard self.setBlockAndData(region, pos, FullBlock(id: Block.mLeaves2.blockId, data: 1))

proc destruct(self: RoofTreeFeature) {.impl: "rooftreefeature_destruct".} =
  discard
