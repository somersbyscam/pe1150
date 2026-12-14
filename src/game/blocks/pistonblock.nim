import api

template circuitCreate(system: ptr CircuitSystem, pos: BlockPos, region: BlockSource, dir: int8, T: typedesc, make: untyped, typeId: uint64): untyped =
  block:
    var r: BaseCircuitComponent
    if not system.lockGraph:
      r = system[].createComponent(pos, dir, make)
      if not region.isNil:
        r.chunkPos = region.placeChunkPos
    else:
      r = system.sceneGraph.getComponent(pos, typeId)
      if r.isNil:
        r = system.sceneGraph.getFromPendingAdd(pos, typeId)
    T(r)

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: PistonBlock, name: string, id: int32, a2: PistonBlockType) {.impl: "pistonblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(0x20)))
  self.pistonType = a2
  self.setSolid(false)
  self.setPushesOutItems(true)
  discard self.addProperty(BlockProperty(0x4000000))
  self.blockEntityType = BlockEntityType(0x12)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getVariant(self: PistonBlock, a0: int32): int32 {.impl: "pistonblock_getVariant".} =
  0

proc getMappedFace(self: PistonBlock, a0: int8, a1: int32): int32 {.impl: "pistonblock_getMappedFace".} =
  let st = Block.mPiston.getBlockState(BlockStateBlockStates(0xf))
  if cast[uint8](a0) > 5:
    return 3
  let v = stateGet(st, a1 and 0xff)
  var r = 3'i32
  var b = false
  case a0
  of 0:
    if v == 1:
      r = 0
    else:
      b = v == 0
  of 1:
    if v == 0:
      return 0
    return (if v == 1: 1 else: 3)
  of 2:
    if v == 2:
      return 0
    return (if v == 3: 1 else: 3)
  of 3:
    if v == 3:
      r = 0
    else:
      b = v == 2
  of 4:
    if v == 4:
      r = 0
    else:
      b = v == 5
  else:
    r = (if v == 5: 0 else: 3)
    b = v == 4
  if b: 1 else: r

proc getSpawnResourcesAuxValue(self: PistonBlock, aux: uint8): uint8 {.impl: "pistonblock_getSpawnResourcesAuxValue".} =
  uint8(stateGet(self.getBlockState(BlockStateBlockStates(0xf)), aux))

proc getPlacementDataValue(self: PistonBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "pistonblock_getPlacementDataValue".} =
  int32(Block.getPlacementFacingAll(a0, a1, 180.0'f32))

proc onLoaded(self: PistonBlock, a0: BlockSource, a1: BlockPos) {.impl: "pistonblock_onLoaded".} =
  if not a0.getLevel2().isClientSide():
    let system = a0.getDimension2().getCircuitSystem()
    let fb = a0.getBlockAndData(a1)
    let face = cast[int8](stateGet(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), fb.data) and 0xff)

    let consumer = circuitCreate(system, a1, a0, face, PistonConsumer, newPistonConsumer(), 0x4d435049'u64)
    consumer.setBlockPowerFace(face)
    let be = a0.getBlockEntity(a1)
    if not be.isNil:
      consumer.setStrength(if PistonBlockEntity(be).isExpanded(): Redstone.SIGNAL_MAX else: Redstone.SIGNAL_MIN)

proc onPlace(self: PistonBlock, a0: BlockSource, a1: BlockPos) {.impl: "pistonblock_onPlace".} =
  Block_onPlace(self, a0, a1)
  self.onLoaded(a0, a1)

proc onRedstoneUpdate(self: PistonBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: bool) {.impl: "pistonblock_onRedstoneUpdate".} =
  discard

proc asItemInstance(self: PistonBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "pistonblock_asItemInstance".} =
  let st = self.getBlockState(BlockStateBlockStates(0xf))
  let blk = if int32(self.pistonType) == 1: Block.mStickyPiston else: Block.mPiston
  initItemInstance(blk, 1, int32((1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff))

proc isSticky(self: PistonBlock): bool {.impl: "pistonblock_isSticky".} =
  int32(self.pistonType) == 1

proc canProvideSupport(self: PistonBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: BlockSupportType): bool {.impl: "pistonblock_canProvideSupport".} =
  true

proc spawnResources(self: PistonBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: float32, a4: int32) {.impl: "pistonblock_spawnResources".} =
  let st = self.getBlockState(BlockStateBlockStates(0xf))
  let aux = int32((1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)
  let blk = if int32(self.pistonType) == 1: Block.mStickyPiston else: Block.mPiston
  discard self.popResource(a0, a1, initItemInstance(blk, 1, aux))

proc neighborChanged(self: PistonBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "pistonblock_neighborChanged".} =
  let data = a0.getData(a1)
  let face = int32(cast[int8](stateGet(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), data) and 0xff))
  if face < 0 or face > 5:
    return
  let off = PistonBlock.ARM_DIRECTION_OFFSETS[face]
  if off.x + a1.x == a2.x and a1.y + off.y == a2.y and off.z + a1.z == a2.z:
    if a0.getBlockID(a2).value != Block.mPistonArm.blockId.value:
      let be = a0.getBlockEntity(a1)
      if not be.isNil:
        let pe = PistonBlockEntity(be)
        if not pe.isRetracting():
          if 0.0001'f32 < pe.getProgress(0'f32):
            self.spawnResources(a0, a1, int32(data), 1'f32, 0)
            discard a0.setBlock(a1, BlockID.AIR, 3)

proc canBeSilkTouched(self: PistonBlock): bool {.impl: "pistonblock_canBeSilkTouched".} =
  false

proc getSecondPart(self: PistonBlock, region: BlockSource, pos: BlockPos, outPos: var BlockPos): bool {.impl: "pistonblock_getSecondPart".} =
  let be = region.getBlockEntity(pos)
  if be.isNil or zfNe(PistonBlockEntity(be).getProgress(1'f32), 0'f32):
    let data = region.getData(pos)
    let face = int32(cast[int8](stateGet(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), data) and 0xff))
    if face < 0 or face > 5:
      return false
    let off = PistonBlock.ARM_DIRECTION_OFFSETS[face]
    outPos = BlockPos(x: off.x + pos.x, y: off.y + pos.y, z: off.z + pos.z)
    return true
  false

proc shouldConnectToRedstone(self: PistonBlock, a0: BlockSource, a1: BlockPos, a2: int32): bool {.impl: "pistonblock_shouldConnectToRedstone".} =
  let data = a0.getData(a1)
  (stateGet(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), data) and 0xff) != uint32(uint8(Direction.DIRECTION_FACING[a2]))

proc breaksFallingBlocks(self: PistonBlock, a0: int32): bool {.impl: "pistonblock_breaksFallingBlocks".} =
  false

proc destruct(self: PistonBlock) {.impl: "pistonblock_destruct".} =
  Block_destruct(self)
