import api
import game/blocks/blockstypes

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc getFacingData(T: typedesc[VineBlock], a0: int32): int32 {.impl: "vineblock_getFacingData".} =
  if (uint32(a0) or 1'u32) != 1'u32:
    return int32(1'u32 shl (uint32(Direction.FACING_DIRECTION[a0]) and 0x1f))
  0

proc construct(self: VineBlock, name: string, id: int32) {.impl: "vineblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(9)))
  Block_setTicking(self, true)
  self.setSolid(false)
  self.properties = BlockProperty(0x2000000)
  self.renderLayer = BlockRenderLayer(6)
  self.canBuildOver = true
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getVisualShape(self: VineBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "vineblock_getVisualShape".} =
  var l14 = 0.0625'f32
  let data = region.getData(pos)
  var l18, l1c, l20, l24, l28: float32
  let v = stateValue(self, 0x29, data)
  var f13 = 0'f32
  var f16 = 0'f32
  if (VineBlock.VINE_WEST and v) != 0:
    l24 = 0.0625'f32
    l18 = 0'f32
    l1c = 0'f32
    l20 = 0'f32
    l28 = 1'f32
    f13 = 0.0625'f32
    f16 = 1'f32
  if (VineBlock.VINE_EAST and v) != 0:
    l18 = 0'f32
    l24 = 1'f32
    l1c = 0'f32
    l20 = 0'f32
    l28 = 1'f32
    f13 = 1'f32
    f16 = 1'f32
  var f15: float32
  if (VineBlock.VINE_NORTH and v) == 0:
    f15 = f16
  else:
    let p = if not (f16 >= 0.0625'f32): l14 else: l28
    l28 = p
    l20 = 0'f32
    l18 = 0'f32
    l24 = 1'f32
    l1c = 0'f32
    f13 = 1'f32
    f16 = 1'f32
    f15 = p
  if (VineBlock.VINE_SOUTH and v) != 0:
    l20 = 0'f32
    l28 = 1'f32
    l18 = 0'f32
    l24 = 1'f32
    l1c = 0'f32
    f13 = 1'f32
    f16 = 1'f32
    f15 = 1'f32
  var f10 = 0'f32
  if v == 0:
    let above = Block.mBlocks[region.getBlockID(pos.x, pos.y + 1, pos.z).value]
    if not above.isType(Block.mAir) and (above.hasProperty(BlockProperty(0x200000)) or above.hasProperty(BlockProperty(0x100000))):
      if above.material.getBlocksMotion():
        if not above.isType(Block.mInvisibleBedrock):
          l18 = 0'f32
          l24 = 1'f32
          l20 = 0'f32
          l28 = 1'f32
          f10 = l1c
          f13 = 1'f32
          f16 = 1'f32
          f15 = 1'f32
  let f11 = if f10 <= f16: f10 else: f16
  let f12 = if not (0'f32 > f15): 0'f32 else: f15
  let f14 = if not (0'f32 > f13): 0'f32 else: f13
  let maxX = if 0'f32 < f13: l24 else: l18
  let top = if f16 <= f10: f10 else: f16
  let maxZ = if 0'f32 < f15: l28 else: l20
  bufferAABB.set(f14, f11, f12, maxX, top, maxZ)
  bufferAABB

proc isAcceptableNeighbor(self: VineBlock, blk: Block): bool {.impl: "vineblock_isAcceptableNeighbor".} =
  if not blk.isType(Block.mAir) and (blk.hasProperty(BlockProperty(0x200000)) or blk.hasProperty(BlockProperty(0x100000))):
    if blk.material.getBlocksMotion() and not blk.isType(Block.mInvisibleBedrock):
      return true
  false

proc getAABB(self: VineBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "vineblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  discard self.getVisualShape(region, pos, bufferAABB, true)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc mayPlace(self: VineBlock, a0: BlockSource, a1: BlockPos, a2: int8): bool {.impl: "vineblock_mayPlace".} =
  var p = a1

  case a2
  of 1: p.y = p.y +% 1
  of 2: p.z = p.z +% 1
  of 3: p.z = p.z -% 1
  of 4: p.x = p.x +% 1
  of 5: p.x = p.x -% 1
  else: return false
  self.isAcceptableNeighbor(a0.getBlock(p))

proc getColor(self: VineBlock, a0: int32): int32 {.impl: "vineblock_getColor".} =
  cast[int32](FoliageColor.getDefaultColor())

proc getColor(self: VineBlock, region: BlockSource, pos: BlockPos, aux: uint8): int32 {.impl: "vineblock_getColorV2".} =
  var r, g, b = 0'f32
  let k = cast[float32](0x3b808081'u32)
  let sx = [-4'i32, 0, 4]
  for dx in sx:
    var col = uint32(region.getBiome(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z - 4)).getFoliageColor())
    r = float32(int32((col shr 16) and 0xff)) * k + r
    g = float32(int32((col shr 8) and 0xff)) * k + g
    b = float32(int32(col and 0xff)) * k + b
    if dx != 0:
      col = uint32(region.getBiome(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z)).getFoliageColor())
      r = r + float32(int32((col shr 16) and 0xff)) * k
      g = g + float32(int32((col shr 8) and 0xff)) * k
      b = b + float32(int32(col and 0xff)) * k
    col = uint32(region.getBiome(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + 4)).getFoliageColor())
    r = float32(int32((col shr 16) and 0xff)) * k + r
    g = float32(int32((col shr 8) and 0xff)) * k + g
    b = float32(int32(col and 0xff)) * k + b
  Color(r: r * 0.125'f32, g: g * 0.125'f32, b: b * 0.125'f32, a: 1'f32).toARGB()

proc getMapColor(self: VineBlock, region: BlockSource, pos: BlockPos): Color {.impl: "vineblock_getMapColor".} =
  var r, g, b = 0'f32
  let k = cast[float32](0x3b808081'u32)
  let sx = [-4'i32, 0, 4]
  for dx in sx:
    var col = uint32(region.getBiome(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z - 4)).getMapFoliageColor())
    r = float32(int32((col shr 16) and 0xff)) * k + r
    g = float32(int32((col shr 8) and 0xff)) * k + g
    b = float32(int32(col and 0xff)) * k + b
    if dx != 0:
      col = uint32(region.getBiome(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z)).getMapFoliageColor())
      r = r + float32(int32((col shr 16) and 0xff)) * k
      g = g + float32(int32((col shr 8) and 0xff)) * k
      b = b + float32(int32(col and 0xff)) * k
    col = uint32(region.getBiome(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + 4)).getMapFoliageColor())
    r = float32(int32((col shr 16) and 0xff)) * k + r
    g = float32(int32((col shr 8) and 0xff)) * k + g
    b = float32(int32(col and 0xff)) * k + b
  let m = cast[float32](0x3daaaaab'u32)
  Color(r: r * m, g: g * m, b: b * m, a: 0'f32)

proc neighborChanged(self: VineBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "vineblock_neighborChanged".} =
  if not a0.getLevel2().isClientSide():
    if not self.updateSurvival(a0, a1):
      a0.getLevel2().broadcastDimensionEvent(a0, LevelEvent(0x7d1), initVec3(a1), int32(self.blockId.value), nil)
      self.spawnResources(a0, a1, int32(a0.getData(a1)), 0'f32, 0)
      discard a0.removeBlock(a1)

proc updateSurvival(self: VineBlock, region: BlockSource, pos: BlockPos): bool {.impl: "vineblock_updateSurvival".} =
  let data = uint32(region.getData(pos))
  let above = region.getBlockAndData(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  var cur = data
  if data != 0:
    for face in FacingPlane.HORIZONTAL:
      let bit = uint32(VineBlock.getFacingData(int32(face)))
      if (data and bit) != 0:
        let np = pos.relative(face, 1)
        if self.isAcceptableNeighbor(Block.mBlocks[region.getBlockID(np).value]):
          continue
        if above.id.value != self.blockId.value or (uint32(above.data) and bit) == 0:
          cur = cur and not bit
  if cur == 0:
    if not self.isAcceptableNeighbor(Block.mBlocks[above.id.value]):
      return false
  if cur != data:
    discard region.setBlockAndData(pos, self.blockId, uint8(cur and 0xff), 2, nil)
  true

proc tick(self: VineBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "vineblock_tick".} =
  if a0.getLevel2().isClientSide():
    return
  if (a2.genrand_int32() and 3'u32) != 0:
    return
  var left = 5'i32
  var tooMany = false
  var x = a1.x - 4
  while true:
    var z = a1.z - 4
    while true:
      var y = a1.y - 2
      while true:
        y += 1
        if a0.getBlockID(x, y, z).value == self.blockId.value:
          let before = left
          left -= 1
          if before < 2:
            tooMany = true
            break
        if not (y <= a1.y):
          break
      if tooMany:
        break
      let more = z < a1.z + 4
      z += 1
      if not more:
        break
    if tooMany:
      break
    let more = x < a1.x + 4
    x += 1
    if not more:
      break
  let data = uint32(a0.getData(a1))
  let pick = a2.genrand_int32() mod 6'u32
  if pick == 1:
    if a1.y < int32(a0.maxHeight) - 1 and a0.isEmptyBlock(BlockPos(x: a1.x, y: a1.y + 1, z: a1.z)):
      if tooMany:
        return
      var d = data and a2.genrand_int32() and 0xf'u32
      if d == 0:
        return
      for i in 0'i32 ..< 4'i32:
        let blk = a0.getBlock(a1.x + Direction.STEP_X[i], a1.y + 1, a1.z + Direction.STEP_Z[i])
        if not self.isAcceptableNeighbor(blk):
          d = d and not (1'u32 shl uint32(i))
      if d == 0:
        return
      discard a0.setBlockAndData(a1.x, a1.y + 1, a1.z, self.blockId, uint8(d), 2)
      return
  elif pick - 2'u32 <= 3'u32:
    let face = int32(uint8(Direction.FACING_DIRECTION[int32(pick)]))
    if ((data shr uint32(face)) and 1'u32) == 0:
      if tooMany:
        return
      let bit = 1'u32 shl uint32(face)
      let sx = Direction.STEP_X[face]
      let sz = Direction.STEP_Z[face]
      let id = a0.getBlockID(a1.x + sx, a1.y, a1.z + sz)
      if id.value != 0 and Block.mBlocks[id.value] != nil:
        if not Block.mBlocks[id.value].getMaterial().isSolidBlocking():
          return
        if not Block.mSolid[id.value]:
          return
        discard a0.setBlockAndData(a1.x, a1.y, a1.z, self.blockId, uint8((bit or data) and 0xff), 2)
        return
      let lside = (face + 1) and 3
      let lbit = 1'u32 shl uint32(lside)
      let hasLeft = (lbit and data) != 0
      if hasLeft:
        let blk = a0.getBlock(a1.x + sx + Direction.STEP_X[lside], a1.y, a1.z + sz + Direction.STEP_Z[lside])
        if self.isAcceptableNeighbor(blk):
          discard a0.setBlockAndData(sx + a1.x, a1.y, sz + a1.z, self.blockId, uint8(lbit and 0xff), 2)
          return
      let rside = (face + 3) and 3
      let rbit = 1'u32 shl uint32(rside)
      let hasRight = (data and rbit) != 0
      if hasRight:
        let blk = a0.getBlock(a1.x + sx + Direction.STEP_X[rside], a1.y, a1.z + sz + Direction.STEP_Z[rside])
        if self.isAcceptableNeighbor(blk):
          discard a0.setBlockAndData(sx + a1.x, a1.y, sz + a1.z, self.blockId, uint8(rbit and 0xff), 2)
          return
      let backBit = uint8(1'u32 shl uint32((face + 2) and 3))
      if hasLeft:
        let ox = Direction.STEP_X[lside]
        let oz = Direction.STEP_Z[lside]
        if a0.isEmptyBlock(a1.x + sx + ox, a1.y, a1.z + sz + oz):
          if self.isAcceptableNeighbor(a0.getBlock(a1.x + ox, a1.y, a1.z + oz)):
            discard a0.setBlockAndData(sx + a1.x + ox, a1.y, sz + a1.z + oz, self.blockId, backBit, 2)
            return
      if hasRight:
        let ox = Direction.STEP_X[rside]
        let oz = Direction.STEP_Z[rside]
        if a0.isEmptyBlock(a1.x + sx + ox, a1.y, a1.z + sz + oz):
          if self.isAcceptableNeighbor(a0.getBlock(a1.x + ox, a1.y, a1.z + oz)):
            discard a0.setBlockAndData(sx + a1.x + ox, a1.y, sz + a1.z + oz, self.blockId, backBit, 2)
            return
      if self.isAcceptableNeighbor(a0.getBlock(a1.x + sx, a1.y + 1, a1.z + sz)):
        discard a0.setBlockAndData(sx + a1.x, a1.y, sz + a1.z, self.blockId, 0'u8, 2)
      return
  if a1.y < 2:
    return
  let below = a0.getBlockAndData(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z))
  if below.id.value == 0:
    let d = data and a2.genrand_int32() and 0xf'u32
    if d == 0:
      return
    discard a0.setBlockAndData(a1.x, a1.y - 1, a1.z, self.blockId, uint8(d), 2)
  else:
    if below.id.value != self.blockId.value:
      return
    let d = (data and a2.genrand_int32() and 0xf'u32) or uint32(below.data)
    if uint32(below.data) == d:
      return
    discard a0.setBlockAndData(a1.x, a1.y - 1, a1.z, self.blockId, uint8(d and 0xff), 2)

proc getResource(self: VineBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "vineblock_getResource".} =
  0

proc getResourceCount(self: VineBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "vineblock_getResourceCount".} =
  0

proc playerDestroy(self: VineBlock, a0: Player, a1: BlockPos, a2: int32) {.impl: "vineblock_playerDestroy".} =
  if not a0.getLevel().isClientSide():
    let sel = a0.getSelectedItem()
    if sel[].valid and not sel[].item.isNil and not sel[].isNull() and sel[].item.id == Item.mShears.id:
      discard self.popResource(a0.getRegion(), a1, initItemInstance(Block.mVine, 1, 0))
      return
  Block_playerDestroy(self, a0, a1, a2)

proc getPlacementDataValue(self: VineBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "vineblock_getPlacementDataValue".} =
  var v = 0'u32
  case a2
  of 2: v = VineBlock.VINE_SOUTH
  of 3: v = VineBlock.VINE_NORTH
  of 4: v = VineBlock.VINE_EAST
  of 5: v = VineBlock.VINE_WEST
  else: discard
  let st = self.getBlockState(BlockStateBlockStates(0x29))
  let r = v shl ((st.endBit + 1 - st.numBits) and 0x1f)
  if (r and 0xff) == 0:
    return a4
  int32(r and 0xff)

proc destruct(self: VineBlock) {.impl: "vineblock_destruct".} =
  Block_destruct(self)
