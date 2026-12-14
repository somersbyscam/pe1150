import api

func stateValue(st: BlockState, data: uint8): int32 =
  int32((uint32(data) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f)))

proc construct(self: LiquidBlockDynamic, name: string, id: int32, material: Material) {.impl: "liquidblockdynamic_construct".} =
  construct(LiquidBlock(self), name, id, material)
  Block_setTicking(self, true)

proc spread(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos, depth: int32) {.impl: "liquidblockdynamic_spread".} =
  discard region.setBlockAndData(pos, self.blockId, uint8(depth and 0xff), 3, nil)
  if region.getTickQueue(pos)[].isInstaticking():
    region.updateNeighborsAt(pos)
  region.getTickQueue(pos)[].add(region, pos, self.blockId, self.getTickDelay(region), 0)

proc trySpreadTo(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos, depth: int32) {.impl: "liquidblockdynamic_trySpreadTo".} =
  if pos.y < 0 or not region.hasBlock(pos):
    return
  let mat = region.getMaterial(pos)
  if mat == self.material or mat.isType(MaterialType(6)):
    return
  if region.getBlock(pos).isWaterBlocking():
    return
  let queue = region.getTickQueue(pos)
  if queue == nil:
    return
  if not queue[].isInstaticking():
    let id = region.getBlockID(pos)
    if id.value != 0:
      if self.material.isType(MaterialType(6)):
        self.emitFizzParticle(region, pos)
      else:
        let blk = Block.mBlocks[id.value]
        if blk.waterSpreadCausesSpawn():
          blk.spawnResources(region, pos, int32(region.getData(pos)), 1'f32, 0)
  self.spread(region, pos, depth)

proc canSpreadTo(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos): bool {.impl: "liquidblockdynamic_canSpreadTo".} =
  if pos.y < 0 or not region.hasBlock(pos):
    return false
  let mat = region.getMaterial(pos)
  if mat == self.material or mat.isType(MaterialType(6)):
    return false
  not region.getBlock(pos).isWaterBlocking()

proc tick(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "liquidblockdynamic_tick".} =
  let below = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
  var depth = self.getDepth(region, pos)
  var dropOff = 1'i32
  if self.material.isType(MaterialType(6)):
    dropOff = if region.getDimensionConst().isUltraWarm(): 1 else: 2
  if self.material.isType(MaterialType(6)):
    self.trySpreadFire(region, pos, random)
  var delay = self.getTickDelay(region)
  if depth < 1:
    discard region.setBlockAndData(pos, BlockID(value: self.blockId.value + 1), region.getData(pos), 2, nil)
  else:
    var sources = 0'i32
    var highest = -100'i32
    highest = self.getHighest(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), highest, sources)
    highest = self.getHighest(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), highest, sources)
    highest = self.getHighest(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), highest, sources)
    highest = self.getHighest(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), highest, sources)
    var newDepth = highest + dropOff
    if newDepth > 7:
      newDepth = -1
    if highest < 0:
      newDepth = -1
    let above = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
    if self.getDepth(region, above) >= 0:
      let a = self.getDepth(region, above)
      newDepth = if a > 7: a else: a + 8
    if sources >= 2 and self.material.isType(MaterialType(5)):
      if region.getMaterial(below).isSolid():
        newDepth = 0
      elif region.getMaterial(below) == self.material and region.getData(below) == 0:
        newDepth = 0
    if self.material.isType(MaterialType(6)) and depth < newDepth and depth < 8 and newDepth < 8:
      if (random.genrand_int32() and 3) != 0:
        delay = delay * 4
    if newDepth == depth:
      discard region.setBlockAndData(pos, BlockID(value: self.blockId.value + 1), region.getData(pos), 2, nil)
    else:
      depth = newDepth
      if newDepth < 0:
        discard region.setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)
      else:
        let st = self.getBlockState(BlockStateBlockStates(0x15))
        let data = uint8((uint32(newDepth) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)
        discard region.setBlockAndData(pos, self.blockId, data, 3, nil)
        region.updateNeighborsAt(pos)
        region.getTickQueue(pos)[].add(region, pos, self.blockId, delay, 0)
  if below.y >= 0 and region.hasBlock(below):
    let mat = region.getMaterial(below)
    if mat != self.material and not mat.isType(MaterialType(6)):
      if not region.getBlock(below).isWaterBlocking():
        if self.material.isType(MaterialType(6)) and region.getMaterial(below).isType(MaterialType(5)):
          discard region.setBlockAndData(below, FullBlock(id: Block.mStone.blockId, data: 0), 3, nil)
          self.emitFizzParticle(region, below)
          return
        if depth < 8:
          depth = depth + 8
        self.trySpreadTo(region, below, depth)
        return
  if depth < 0:
    return
  if depth != 0:
    if not region.getBlock(below).isWaterBlocking():
      return
  let spread = self.getSpread(region, pos)
  let n = if depth < 8: dropOff + depth else: 1'i32
  if n > 7:
    return
  if spread[0]:
    self.trySpreadTo(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), n)
  if spread[1]:
    self.trySpreadTo(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), n)
  if spread[2]:
    self.trySpreadTo(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), n)
  if spread[3]:
    self.trySpreadTo(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), n)

proc getHighest(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos, current: int32, sources: var int32): int32 {.impl: "liquidblockdynamic_getHighest".} =
  let d = self.getDepth(region, pos)
  if d < 0:
    return current
  if d == 0:
    inc sources
  let d2 = if d < 8: d else: 0
  if current < 0:
    d2
  elif d2 <= current:
    d2
  else:
    current

proc setStatic(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos) {.impl: "liquidblockdynamic_setStatic".} =
  discard region.setBlockAndData(pos, BlockID(value: self.blockId.value + 1), region.getData(pos), 2, nil)

proc isWaterBlocking(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos): bool {.impl: "liquidblockdynamic_isWaterBlocking".} =
  region.getBlock(pos).isWaterBlocking()

proc getSpread(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos): array[4, bool] {.impl: "liquidblockdynamic_getSpread".} =
  var dist: array[4, int32]
  for i in 0 .. 3:
    dist[i] = 1000
    var n = pos
    case i
    of 0: n.x = n.x - 1
    of 1: n.x = n.x + 1
    of 2: n.z = n.z - 1
    else: n.z = n.z + 1
    let st = self.getBlockState(BlockStateBlockStates(0x15))
    let data = region.getData(n)
    if not region.getBlock(n).isWaterBlocking():
      let same = region.getMaterial(n) == self.material
      if stateValue(st, data) != 0 or not same:
        let under = BlockPos(x: n.x, y: n.y - 1, z: n.z)
        if not region.getBlock(under).isWaterBlocking():
          dist[i] = 0
        else:
          dist[i] = self.getSlopeDistance(region, n, 1, int32(i))
  var m = dist[1]
  if dist[0] < dist[1]:
    m = dist[0]
  if dist[2] <= m:
    m = dist[2]
  if dist[3] <= m:
    m = dist[3]
  [dist[0] == m, dist[1] == m, dist[2] == m, dist[3] == m]

proc getSlopeDistance(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos, pass: int32, fromDirection: int32): int32 {.impl: "liquidblockdynamic_getSlopeDistance".} =
  var best = 1000'i32
  for i in 0'i32 .. 3:
    if (fromDirection == 1 and i == 0) or (fromDirection == 0 and i == 1) or
        (fromDirection == 3 and i == 2) or (fromDirection == 2 and i == 3):
      continue
    var n = pos
    if i == 0: n.x = n.x - 1
    if i == 1: n.x = n.x + 1
    if i == 2: n.z = n.z - 1
    if i == 3: n.z = n.z + 1
    if region.getBlock(n).isWaterBlocking():
      continue
    if region.getMaterial(n) == self.material:
      if stateValue(self.getBlockState(BlockStateBlockStates(0x15)), region.getData(n)) == 0:
        continue
    if not region.getBlock(BlockPos(x: n.x, y: n.y - 1, z: n.z)).isWaterBlocking():
      return pass
    let limit = if self.material.isType(MaterialType(6)): 2'i32 else: 4'i32
    if pass < limit:
      let d = self.getSlopeDistance(region, n, pass + 1, i)
      if d <= best:
        best = d
  best

proc onPlace(self: LiquidBlockDynamic, region: BlockSource, pos: BlockPos) {.impl: "liquidblockdynamic_onPlace".} =
  LiquidBlock_onPlace(self, region, pos)
  if region.getBlockID(pos).value == self.blockId.value:
    region.getTickQueue(pos)[].add(region, pos, self.blockId, self.getTickDelay(region), 0)

proc destruct(self: LiquidBlockDynamic) {.impl: "liquidblockdynamic_destruct".} =
  Block_destruct(self)
