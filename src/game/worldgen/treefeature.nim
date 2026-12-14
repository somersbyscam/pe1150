import api
import game/worldgen/worldgentypes

proc construct(self: TreeFeature, placer: Entity, trunkType: int32, leafType: int32, jungleFeatures: bool) {.impl: "treefeature_construct".} =
  construct(Feature(self), placer)
  self.trunkType = trunkType
  self.leafType = leafType
  self.jungleFeatures = jungleFeatures

proc placeLeaf(self: TreeFeature, region: BlockSource, pos: BlockPos) {.impl: "treefeature_placeLeaf".} =
  let mat = region.getBlock(pos).getMaterial()
  if mat.isType(MaterialType(9)) or mat.isType(MaterialType(0)) or mat.isType(MaterialType(7)):
    discard self.placeBlock(region, pos, FullBlock(id: Block.mLeaves.blockId, data: cast[uint8](self.leafType)))

proc prepareSpawn(self: TreeFeature, region: BlockSource, pos: BlockPos, a2: int32): bool {.impl: "treefeature_prepareSpawn".} =
  if pos.y < 1:
    return false
  if int32(region.maxHeight) <= pos.y + a2:
    return false
  let below = region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  if not Block.mSapling.mayPlaceOn(below):
    return false
  if a2 != -2:
    var ok = true
    var yy = pos.y
    while true:
      var r = if yy != pos.y: 1'i32 else: 0'i32
      if pos.y + a2 - 1 <= yy:
        r = 2
      if ok:
        block columns:
          for xx in pos.x - r .. pos.x + r:
            for zz in pos.z - r .. pos.z + r:
              if yy < 0 or not (yy < int32(region.maxHeight)):
                ok = false
                break columns
              if not self.isFree(region.getBlockID(BlockPos(x: xx, y: yy, z: zz))):
                ok = false
                break columns
      yy = yy + 1
      if yy == a2 + 2 + pos.y: break
    if not ok:
      return false
  discard self.setBlockAndData(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), FullBlock(id: Block.mDirt.blockId, data: 0))
  true

proc isFree(self: TreeFeature, blockId: BlockID): bool {.impl: "treefeature_isFree".} =
  let b = Block.mBlocks[blockId.value]
  if b == nil:
    return true
  let mat = b.getMaterial()
  if mat.isType(MaterialType(0)) or mat.isType(MaterialType(7)):
    return true
  b == Block.mGrass or b == Block.mDirt

proc place(self: TreeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "treefeature_place".} =
  let r = random.genrand_int32()
  self.place(region, pos, random, cast[int32](r mod 3 + 5))

proc place(self: TreeFeature, region: BlockSource, pos: BlockPos, random: var Random, height: int32): bool {.impl: "treefeature_placeV2".} =
  if not self.prepareSpawn(region, pos, height):
    return false
  if self.placeTrunk(region, pos, random, height) != 0:
    let top = pos.y + height
    for yy in top - 3 .. top:
      let rad = -((yy - top) div 2) + 1
      for xx in pos.x - rad .. pos.x + rad:
        let adx = abs(xx - pos.x)
        for zz in pos.z - rad .. pos.z + rad:
          if adx == rad and abs(zz - pos.z) == rad:
            let r = random.genrand_int32()
            if not (yy != top and (r and 1) != 0):
              continue
          self.placeLeaf(region, BlockPos(x: xx, y: yy, z: zz))
    if self.jungleFeatures:
      for yy in top - 3 .. top:
        let rad = -(((yy - height) - pos.y) div 2) + 2
        for xx in pos.x - rad .. pos.x + rad:
          for zz in pos.z - rad .. pos.z + rad:
            self.addJungleFeatures(region, BlockPos(x: xx, y: yy, z: zz), random)
      let r = random.genrand_int32()
      if height > 5 and r mod 5 == 0:
        self.addCocoaPlants(region, pos, random, height)
    discard self.placeBlock(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), FullBlock(id: Block.mDirt.blockId, data: 0))
  true

proc placeFallenTrunk(self: TreeFeature, region: BlockSource, pos: BlockPos, random: var Random, a3: int32) {.impl: "treefeature_placeFallenTrunk".} =
  let dir = int(random.genrand_int32() and 3)
  let dist = cast[int32]((random.genrand_int32() and 1) or 2)
  let d = stat_Facing_DIRECTION[dir + 2]
  let start = BlockPos(x: d.x * dist + pos.x, y: d.y * dist + pos.y, z: dist * d.z + pos.z)
  let h = int32(region.getHeightmap(start))
  if not (h <= pos.y + 1):
    return
  let len = a3 - 2
  var p = BlockPos(x: start.x, y: h, z: start.z)
  if a3 > 2:
    var gaps = 0
    for i in 0 ..< len:
      if not region.isEmptyBlock(p):
        return
      if not region.isSolidBlockingBlock(BlockPos(x: p.x, y: p.y - 1, z: p.z)):
        if gaps > 1:
          return
        gaps = gaps + 1
      else:
        gaps = 0
      p = BlockPos(x: p.x + d.x, y: p.y + d.y, z: p.z + d.z)
  let typeState = Block.mLog.getBlockState(BlockStateBlockStates(0x18))
  discard typeState.getMask()
  let dirState = Block.mLog.getBlockState(BlockStateBlockStates(0xc))
  const dirValue = [2'u32, 2, 1, 1]
  let dirMask = cast[uint8](dirState.getMask() and 0xff)
  let data = ((not dirMask) and cast[uint8]((cast[uint32](self.trunkType) shl ((typeState.endBit + 1 - typeState.numBits) and 0x1f)) and 0xff)) or
    cast[uint8]((dirValue[dir] shl ((dirState.endBit + 1 - dirState.numBits) and 0x1f)) and 0xff)
  p = BlockPos(x: start.x, y: h, z: start.z)
  if a3 > 2:
    for i in 0 ..< len:
      discard self.setBlockAndData(region, p, FullBlock(id: Block.mLog.blockId, data: data))
      if random.genrand_int32() mod 10 == 0:
        let above = BlockPos(x: p.x, y: p.y + 1, z: p.z)
        if region.isEmptyBlock(above):
          let brown = not (random.nextFloat() >= 0.5'f32)
          let blk = if brown: Block.mBrownMushroom else: Block.mRedMushroom
          discard self.setBlockAndData(region, above, FullBlock(id: blk.blockId, data: 0))
      p = BlockPos(x: p.x + d.x, y: p.y + d.y, z: p.z + d.z)

proc placeTrunk(self: TreeFeature, region: BlockSource, pos: BlockPos, random: var Random, a3: int32): uint8 {.impl: "treefeature_placeTrunk".} =
  var fallen = false
  if not self.getManuallyPlaced():
    fallen = random.genrand_int32() mod 80 == 0
  var vineChance = 0.0'f32
  if self.trunkType != 2:
    vineChance = 0.75'f32
  if not fallen and self.trunkType != 2:
    if not self.jungleFeatures:
      vineChance = if random.genrand_int32() mod 12 == 0: 1.0'f32 else: 0.0'f32
    else:
      vineChance = 0.3333333432674408'f32
  var n = a3
  if fallen:
    self.placeFallenTrunk(region, pos, random, a3)
    n = 1
  elif a3 < 1:
    return 1
  let vine = Block.mVine.blockId
  for i in 0'i32 ..< n:
    let p = BlockPos(x: pos.x, y: pos.y + i, z: pos.z)
    let id = region.getBlockID(p).value
    if id == 0 or id == Block.mLeaves.blockId.value or id == Block.mDirt.blockId.value or
        id == Block.mGrass.blockId.value:
      let state = Block.mLog.getBlockState(BlockStateBlockStates(0x18))
      discard state.getMask()
      let data = cast[uint8]((cast[uint32](self.trunkType) shl ((state.endBit + 1 - state.numBits) and 0x1f)) and 0xff)
      discard self.placeBlock(region, p, FullBlock(id: Block.mLog.blockId, data: data))
      if zfNe(vineChance, 0.0'f32):
        var q = BlockPos(x: p.x - 1, y: p.y, z: p.z)
        if not (random.nextFloat() >= vineChance) and region.isEmptyBlock(q):
          discard self.placeBlock(region, q, FullBlock(id: vine, data: cast[uint8](rawInt(VineBlock.VINE_EAST))))
        q = BlockPos(x: p.x + 1, y: p.y, z: p.z)
        if not (random.nextFloat() >= vineChance) and region.isEmptyBlock(q):
          discard self.placeBlock(region, q, FullBlock(id: vine, data: cast[uint8](rawInt(VineBlock.VINE_WEST))))
        q = BlockPos(x: p.x, y: p.y, z: p.z - 1)
        if not (random.nextFloat() >= vineChance) and region.isEmptyBlock(q):
          discard self.placeBlock(region, q, FullBlock(id: vine, data: cast[uint8](rawInt(VineBlock.VINE_SOUTH))))
        q = BlockPos(x: p.x, y: p.y, z: p.z + 1)
        if not (random.nextFloat() >= vineChance) and region.isEmptyBlock(q):
          discard self.placeBlock(region, q, FullBlock(id: vine, data: cast[uint8](rawInt(VineBlock.VINE_NORTH))))
  (if fallen: 0'u8 else: 1'u8)

proc addJungleFeatures(self: TreeFeature, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "treefeature_addJungleFeatures".} =
  if region.getBlockID(pos).value != Block.mLeaves.blockId.value:
    return
  var q = BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)
  if (random.genrand_int32() and 3) == 0 and region.getBlockID(q).value == 0:
    self.addVine(region, q, rawInt(VineBlock.VINE_EAST))
  q = BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)
  if (random.genrand_int32() and 3) == 0 and region.getBlockID(q).value == 0:
    self.addVine(region, q, rawInt(VineBlock.VINE_WEST))
  q = BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)
  if (random.genrand_int32() and 3) == 0 and region.getBlockID(q).value == 0:
    self.addVine(region, q, rawInt(VineBlock.VINE_SOUTH))
  q = BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)
  if (random.genrand_int32() and 3) == 0 and region.getBlockID(q).value == 0:
    self.addVine(region, q, rawInt(VineBlock.VINE_NORTH))

proc addCocoaPlants(self: TreeFeature, region: BlockSource, pos: BlockPos, random: var Random, a3: int32) {.impl: "treefeature_addCocoaPlants".} =
  for i in 0 ..< 4:
    if (random.genrand_int32() and 3) == 0:
      let r = random.genrand_int32()
      let o = int(cast[uint8](Direction.DIRECTION_OPPOSITE[i]))
      let q = BlockPos(x: pos.x + Direction.STEP_X[o], y: pos.y + a3 - 5, z: pos.z + Direction.STEP_Z[o])
      let data = cast[uint8](((r mod 3) * 4) and 0xff) or uint8(i)
      discard self.placeBlock(region, q, FullBlock(id: Block.mCocoa.blockId, data: data))
  for i in 0 ..< 4:
    if random.genrand_int32() mod 3 == 0:
      let r = random.genrand_int32()
      let o = int(cast[uint8](Direction.DIRECTION_OPPOSITE[i]))
      let q = BlockPos(x: pos.x + Direction.STEP_X[o], y: pos.y + a3 - 4, z: pos.z + Direction.STEP_Z[o])
      let data = cast[uint8](((r mod 3) * 4) and 0xff) or uint8(i)
      discard self.placeBlock(region, q, FullBlock(id: Block.mCocoa.blockId, data: data))

proc addVine(self: TreeFeature, region: BlockSource, pos: BlockPos, a2: int32) {.impl: "treefeature_addVine".} =
  let blk = FullBlock(id: Block.mVine.blockId, data: cast[uint8](a2 and 0xff))
  discard self.placeBlock(region, pos, blk)
  var q = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
  if region.getBlockID(q).value == 0:
    var n = 4
    while true:
      discard self.placeBlock(region, q, blk)
      q.y = q.y - 1
      let id = region.getBlockID(q).value
      if n < 2:
        return
      n = n - 1
      if id != 0: break

proc isFree(self: TreeFeature, material: Material): bool {.impl: "treefeature_isFreeV2".} =
  material.isType(MaterialType(0)) or material.isType(MaterialType(7))

proc getTrunkType(self: TreeFeature): int32 {.impl: "treefeature_getTrunkType".} =
  self.trunkType

proc getLeafType(self: TreeFeature): int32 {.impl: "treefeature_getLeafType".} =
  self.leafType

proc destruct(self: TreeFeature) {.impl: "treefeature_destruct".} =
  discard
