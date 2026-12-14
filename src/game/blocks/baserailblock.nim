import api
import game/blocks/blockstypes

proc isRailId(id: uint8): bool =
  id == Block.mRail.blockId.value or id == Block.mGoldenRail.blockId.value or
    id == Block.mDetectorRail.blockId.value or id == Block.mActivatorRail.blockId.value

proc railAt(region: BlockSource, x, y, z: int32): bool =
  isRailId(region.getBlockID(BlockPos(x: x, y: y, z: z)).value)

proc newRail(region: BlockSource, pos: BlockPos): ref BaseRailBlockRail =
  result = new(BaseRailBlockRail)
  construct(result[], region, pos)

proc connectsColumn(connections: seq[BlockPos], x, z: int32): bool =
  for c in connections:
    if c.x == x and c.z == z:
      return true
  false

proc construct(self: var BaseRailBlockRail, region: BlockSource, pos: BlockPos) {.impl: "baserailblock_construct".} =
  self.region = region
  self.pos = pos
  self.connections.setLen(0)
  var data = region.getBlockAndData(pos)
  let blk = Block.mBlocks[data.id.value]
  if blk != nil and blk of BaseRailBlock and BaseRailBlock(blk).usesDataBit and blk.getBlockState(BlockStateBlockStates(0x1f)).isInitialized():
    self.usesDataBit = true
    data.data = uint8(not blk.getBlockState(BlockStateBlockStates(0x1f)).getMask() and uint32(data.data))
  else:
    self.usesDataBit = false
  self.updateConnections(int32(data.data))

proc updateConnections(self: var BaseRailBlockRail, direction: int32) {.impl: "baserailblock_updateConnections".} =
  self.connections.setLen(0)
  let x = self.pos.x
  let y = self.pos.y
  let z = self.pos.z
  if cast[uint32](direction) > 9'u32:
    return
  let north = BlockPos(x: x, y: y, z: z - 1)
  let south = BlockPos(x: x, y: y, z: z + 1)
  let east = BlockPos(x: x + 1, y: y, z: z)
  let west = BlockPos(x: x - 1, y: y, z: z)
  case direction
  of 0:
    self.connections.add north
    self.connections.add south
  of 1:
    self.connections.add west
    self.connections.add east
  of 2, 3:
    self.connections.add BlockPos(x: x - 1, y: y + 1, z: z)
    self.connections.add east
  of 4:
    self.connections.add BlockPos(x: x, y: y + 1, z: z - 1)
    self.connections.add south
  of 5:
    self.connections.add north
    self.connections.add BlockPos(x: x, y: y + 1, z: z + 1)
  of 6:
    self.connections.add east
    self.connections.add south
  of 7:
    self.connections.add west
    self.connections.add south
  of 8:
    self.connections.add west
    self.connections.add north
  else:
    self.connections.add east
    self.connections.add north

proc removeSoftConnections(self: var BaseRailBlockRail) {.impl: "baserailblock_removeSoftConnections".} =
  var i = 0
  while i < self.connections.len:
    let r = self.getRail(self.connections[i])
    if r != nil and connectsColumn(r.connections, self.pos.x, self.pos.z):
      self.connections[i] = r.pos
      inc i
    else:
      self.connections.delete(i)

proc getRail(self: var BaseRailBlockRail, pos: BlockPos): ref BaseRailBlockRail {.impl: "baserailblock_getRail".} =
  if isRailId(self.region.getBlockID(pos).value):
    return newRail(self.region, pos)
  let above = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
  if isRailId(self.region.getBlockID(above).value):
    return newRail(self.region, above)
  let below = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
  if isRailId(self.region.getBlockID(below).value):
    return newRail(self.region, below)
  nil

proc connectsTo(self: var BaseRailBlockRail, rail: var BaseRailBlockRail): bool {.impl: "baserailblock_connectsTo".} =
  connectsColumn(self.connections, rail.pos.x, rail.pos.z)

proc isRail(T: typedesc[BaseRailBlock], region: BlockSource, pos: BlockPos): bool {.impl: "baserailblock_isRail".} =
  isRailId(region.getBlockID(pos).value)

proc hasConnection(self: var BaseRailBlockRail, pos: BlockPos): bool {.impl: "baserailblock_hasConnection".} =
  connectsColumn(self.connections, pos.x, pos.z)

proc canConnectTo(self: var BaseRailBlockRail, rail: var BaseRailBlockRail): bool {.impl: "baserailblock_canConnectTo".} =
  if connectsColumn(self.connections, rail.pos.x, rail.pos.z):
    return true
  self.connections.len != 2

proc connectTo(self: var BaseRailBlockRail, rail: var BaseRailBlockRail) {.impl: "baserailblock_connectTo".} =
  self.connections.add rail.pos
  let x = self.pos.x
  let z = self.pos.z
  let n = connectsColumn(self.connections, x, z - 1)
  let s = connectsColumn(self.connections, x, z + 1)
  let w = connectsColumn(self.connections, x - 1, z)
  let e = connectsColumn(self.connections, x + 1, z)
  var dir = if w or e: 1'u8 elif n or s: 0'u8 else: 0xff'u8
  var slopes = true
  if not self.usesDataBit:
    let corner = if w and n and not s and not e: 8'u8 elif s and w and not n and not e: 7'u8 else: 6'u8
    if not w and not n and s and e:
      dir = corner
    if s and w and not n and not e:
      dir = corner
    if w and n and not s and not e:
      dir = corner
    if n and e and not s and not w:
      dir = 9
      slopes = false
  if slopes:
    let up = self.pos.y + 1
    if dir == 1:
      let east = if railAt(self.region, x + 1, up, z): 2'u8 else: 1'u8
      dir = if railAt(self.region, x - 1, up, z): 3'u8 else: east
    elif dir == 0:
      let north = if railAt(self.region, x, up, z - 1): 4'u8 else: 0'u8
      dir = if railAt(self.region, x, up, z + 1): 5'u8 else: north
  var data = 0'u8
  let full = self.region.getBlockAndData(self.pos)
  let blk = Block.mBlocks[full.id.value]
  if blk != nil:
    if blk.getBlockState(BlockStateBlockStates(0x20)).isInitialized():
      data = uint8((uint32(dir) shl ((blk.getBlockState(BlockStateBlockStates(0x20)).endBit + 1'u32 - blk.getBlockState(BlockStateBlockStates(0x20)).numBits) and 0x1f)) and 0xff)
    if self.usesDataBit and blk.getBlockState(BlockStateBlockStates(0x1f)).isInitialized():
      data = stateWith(blk, 0x1f, data, stateValue(blk, 0x1f, full.data))
  discard self.region.setBlockAndData(self.pos, FullBlock(id: self.region.getBlockID(self.pos), data: data), 3, nil)
  BaseRailBlock.createCircuitComponent(self.region, self.pos, 0)

proc createCircuitComponent(T: typedesc[BaseRailBlock], region: BlockSource, pos: BlockPos, aux: uint8) {.impl: "baserailblock_createCircuitComponent".} =
  let full = region.getBlockAndData(pos)
  let golden = Block.mGoldenRail.blockId.value
  if full.id.value == golden or full.id.value == Block.mActivatorRail.blockId.value:
    let cur = region.getBlockAndData(pos)
    let blk = Block.mBlocks[cur.id.value]
    var v = 0'u32
    if blk != nil and blk.getBlockState(BlockStateBlockStates(0x20)).isInitialized():
      v = stateValue(blk, 0x20, cur.data)
    let face = if v != 1: (if (v or 1) == 3: 4'i8 else: 3'i8) else: 4'i8
    if not region.getLevel2().isClientSide():
      let system = region.getDimension2().getCircuitSystem()
      if system[].isAvailableAt(pos):
        system[].removeComponents(pos)
      let comp = createCircuit(system, pos, region, face, BaseRailTransporter, (block:
        let t = BaseRailTransporter()
        construct(BaseCircuitComponent(t))
        t), 0x4d435052'u64)
      if comp != nil:
        comp.railType = if full.id.value == golden: 1'i32 else: 0'i32
  else:
    let blk = Block.mBlocks[full.id.value]
    if blk != nil and blk.getBlockState(BlockStateBlockStates(0x20)).isInitialized():
      if stateValue(blk, 0x20, full.data) > 5:
        if not region.getLevel2().isClientSide():
          let system = region.getDimension2().getCircuitSystem()
          if not system[].isAvailableAt(pos):
            discard createCircuit(system, pos, region, 1'i8, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)

proc isFacingWestEast(T: typedesc[BaseRailBlock], region: BlockSource, pos: BlockPos): bool {.impl: "baserailblock_isFacingWestEast".} =
  let full = region.getBlockAndData(pos)
  let blk = Block.mBlocks[full.id.value]
  var v = 0'u32
  if blk != nil and blk.getBlockState(BlockStateBlockStates(0x20)).isInitialized():
    v = stateValue(blk, 0x20, full.data)
  v == 1 or (v or 1) == 3

proc onRedstoneUpdate(self: BaseRailBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "baserailblock_onRedstoneUpdate".} =
  if not region.getLevel2().isClientSide() and not isFirstTime:
    let system = region.getDimension2().getCircuitSystem()
    system.lockGraph = true
    var rail = initBaseRailBlockRail(region, pos)
    rail.place(strength != 0, true)
    system.lockGraph = false

proc place(self: var BaseRailBlockRail, powered: bool, first: bool) {.impl: "baserailblock_place".} =
  let x = self.pos.x
  let y = self.pos.y
  let z = self.pos.z
  let n = self.hasNeighborRail(BlockPos(x: x, y: y, z: z - 1))
  let s = self.hasNeighborRail(BlockPos(x: x, y: y, z: z + 1))
  let w = self.hasNeighborRail(BlockPos(x: x - 1, y: y, z: z))
  let e = self.hasNeighborRail(BlockPos(x: x + 1, y: y, z: z))
  var dir = if not n and not s: (if w or e: 1'u8 else: 0xff'u8) elif w or e: 0xff'u8 else: 0'u8
  var slopes = true
  if not self.usesDataBit:
    let corner = if w and n and not s and not e: 8'u8 elif s and w and not n and not e: 7'u8 else: 6'u8
    if not w and not n and s and e:
      dir = corner
    if s and w and not n and not e:
      dir = corner
    if w and n and not s and not e:
      dir = corner
    if n and e and not s and not w:
      dir = 9
      slopes = false
  if slopes and dir == 0xff:
    dir = if w or e: 1'u8 elif not (n or s): 0xff'u8 else: 0'u8
    if not self.usesDataBit:
      if powered:
        let a = if s: (if w: 7'u8 else: 6'u8) else: 6'u8
        let b = if e: 9'u8 else: a
        let c = if n: b else: a
        var d = if w or e: c else: dir
        if not s:
          d = dir
        let t = if e: c else: d
        let f = if n: t else: d
        if n and w:
          dir = 8
          slopes = false
        else:
          dir = f
      else:
        let a = if n: (if e: 9'u8 else: 8'u8) else: 8'u8
        let b = if w: 7'u8 else: a
        let c = if s: b else: a
        var d = if w or e: c else: dir
        if not n:
          d = dir
        let t = if w: c else: d
        let f = if s: t else: d
        if s and e:
          dir = 6
          slopes = false
        else:
          dir = f
  if slopes:
    let up = y + 1
    if dir == 1:
      let east = if railAt(self.region, x + 1, up, z): 2'u8 else: 1'u8
      dir = if railAt(self.region, x - 1, up, z): 3'u8 else: east
    elif dir == 0:
      let north = if railAt(self.region, x, up, z - 1): 4'u8 else: 0'u8
      dir = if railAt(self.region, x, up, z + 1): 5'u8 else: north
    elif dir > 15:
      dir = 0
  self.updateConnections(int32(dir))
  var data = 0'u8
  let full = self.region.getBlockAndData(self.pos)
  let blk = Block.mBlocks[full.id.value]
  if blk != nil:
    if blk.getBlockState(BlockStateBlockStates(0x20)).isInitialized():
      data = blockStateShift(blk.getBlockState(BlockStateBlockStates(0x20)), uint32(dir))
    if self.usesDataBit and powered and blk.getBlockState(BlockStateBlockStates(0x1f)).isInitialized():
      let st = blk.getBlockState(BlockStateBlockStates(0x1f))
      data = uint8(not st.getMask() and uint32(data) and 0xff) or blockStateShift(st, 1)
  if first or self.region.getData(self.pos) != data:
    discard self.region.setBlockAndData(self.pos, FullBlock(id: self.region.getBlockID(self.pos), data: data), 2, nil)
    BaseRailBlock.createCircuitComponent(self.region, self.pos, 0)
    var i = 0
    while i < self.connections.len:
      let r = self.getRail(self.connections[i])
      if r != nil:
        r[].removeSoftConnections()
        if r[].canConnectTo(self):
          r[].connectTo(self)
      inc i

proc hasNeighborRail(self: var BaseRailBlockRail, pos: BlockPos): bool {.impl: "baserailblock_hasNeighborRail".} =
  let r = self.getRail(pos)
  if r == nil:
    return false
  r[].removeSoftConnections()
  r[].canConnectTo(self)

proc isRail(T: typedesc[BaseRailBlock], id: int32): bool {.impl: "baserailblock_isRailV2".} =
  id >= 0 and id <= 255 and isRailId(uint8(id))

proc construct(self: BaseRailBlock, name: string, id: int32, usesDataBit: bool) {.impl: "baserailblock_constructV2".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xf)))
  self.usesDataBit = usesDataBit
  Block_setVisualShape(self, Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.125'f32, z: 1'f32))
  self.setSolid(false)
  self.properties = BlockProperty(0)
  self.renderLayer = BlockRenderLayer(6)
  self.thickness = 0.07'f32
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc isUsesDataBit(self: BaseRailBlock): bool {.impl: "baserailblock_isUsesDataBit".} =
  self.usesDataBit

proc getAABB(self: BaseRailBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "baserailblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  let v = stateValue(self, 0x20, region.getData(pos))
  let h = if v - 2'u32 < 5'u32: 0.5'f32 else: 0.0625'f32
  bufferAABB.set(Vec3.ZERO, Vec3(x: 1'f32, y: h, z: 1'f32))
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc getVisualShape(self: BaseRailBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "baserailblock_getVisualShape".} =
  var v = aux
  if self.usesDataBit:
    v = uint8(stateValue(self, 0x20, aux))
  let h = if v - 2'u8 < 4'u8: 0.625'f32 else: 0.125'f32
  bufferAABB.set(0'f32, 0'f32, 0'f32, 1'f32, h, 1'f32)
  bufferAABB

proc getResourceCount(self: BaseRailBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "baserailblock_getResourceCount".} =
  1

proc mayPlace(self: BaseRailBlock, region: BlockSource, pos: BlockPos): bool {.impl: "baserailblock_mayPlace".} =
  region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(1))

proc updatePlacement(self: BaseRailBlock, region: BlockSource, pos: BlockPos, neighborId: int32) {.impl: "baserailblock_updatePlacement".} =
  if region.getLevel2().isClientSide():
    return
  let full = region.getBlockAndData(pos)
  var d = full.data
  if self.usesDataBit:
    let st = Block.mBlocks[full.id.value].getBlockState(BlockStateBlockStates(0x1f))
    if st.isInitialized():
      d = uint8(not st.getMask() and uint32(d) and 0xff)
  if region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(1)):
    var keep = true
    case d
    of 2: keep = region.canProvideSupport(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), 1, BlockSupportType(1))
    of 3: keep = region.canProvideSupport(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), 1, BlockSupportType(1))
    of 4: keep = region.canProvideSupport(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), 1, BlockSupportType(1))
    of 5: keep = region.canProvideSupport(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), 1, BlockSupportType(1))
    else: discard
    if keep:
      self.updateState(region, pos, int32(full.data), int32(d), neighborId)
      return
  self.spawnResources(region, pos, int32(full.data), 1.0'f32, 0)
  discard region.setBlockAndData(pos, FullBlock(id: BlockID.AIR, data: 0), 3, nil)

proc onLoaded(self: BaseRailBlock, region: BlockSource, pos: BlockPos) {.impl: "baserailblock_onLoaded".} =
  discard region.getBlockAndData(pos)
  BaseRailBlock.createCircuitComponent(region, pos, 0)

proc isRailBlock(self: BaseRailBlock): bool {.impl: "baserailblock_isRailBlock".} =
  true

proc onPlace(self: BaseRailBlock, region: BlockSource, pos: BlockPos) {.impl: "baserailblock_onPlace".} =
  if not region.getLevel2().isClientSide():
    self.updateDir(region, pos, true)
    if self.usesDataBit:
      self.updatePlacement(region, pos, int32(self.blockId.value))
  if region.getBlockID(pos).value == self.blockId.value:
    self.onLoaded(region, pos)
    self.updatePlacement(region, pos, int32(self.blockId.value))

proc updateDir(self: BaseRailBlock, region: BlockSource, pos: BlockPos, first: bool) {.impl: "baserailblock_updateDir".} =
  if region.getLevel2().isClientSide():
    return
  let system = region.getDimension2().getCircuitSystem()
  var rail = initBaseRailBlockRail(region, pos)
  let strength = system[].getStrength(pos)
  rail.place(strength != 0, first)

proc neighborChanged(self: BaseRailBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "baserailblock_neighborChanged".} =
  self.updatePlacement(region, pos, int32(region.getBlockID(neighborPos).value))

proc updateState(self: BaseRailBlock, region: BlockSource, pos: BlockPos, a2: int32, a3: int32, a4: int32) {.impl: "baserailblock_updateState".} =
  discard

proc asItemInstance(self: BaseRailBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "baserailblock_asItemInstance".} =
  initItemInstance(int32(self.blockId.value), 1'i32, 0'i32)

proc destruct(self: BaseRailBlock) {.impl: "baserailblock_destruct".} =
  Block_destruct(self)
