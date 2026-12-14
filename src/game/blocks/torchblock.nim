import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: TorchBlock, name: string, id: int32) {.impl: "torchblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xf)))
  self.setSolid(false)
  self.properties = BlockProperty(0x42000000)
  self.setVisualShape(Vec3(x: 0'f32, y: 0.2'f32, z: 0.35'f32), Vec3(x: 0.3'f32, y: 0.8'f32, z: 0.65'f32))
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getAABB(self: TorchBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "torchblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  discard self.getVisualShape(region, pos, bufferAABB, true)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc getIconYOffset(self: TorchBlock): int32 {.impl: "torchblock_getIconYOffset".} =
  -3

proc mayPlace(self: TorchBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "torchblock_mayPlace".} =
  for face in [2'i8, 3, 5, 4]:
    if a0.canProvideSupport(a1.neighbor(Facing.OPPOSITE_FACING[int(face)]), face, BlockSupportType(0)):
      return true
  a0.canProvideSupport(a1.neighbor(Facing.OPPOSITE_FACING[1]), 1, BlockSupportType(0))

proc canBePlacedOn(self: TorchBlock, region: BlockSource, pos: BlockPos, a2: int8): bool {.impl: "torchblock_canBePlacedOn".} =
  region.canProvideSupport(pos.neighbor(Facing.OPPOSITE_FACING[int(a2)]), a2, BlockSupportType(0))

proc getPlacementDataValue(self: TorchBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "torchblock_getPlacementDataValue".} =
  let region = a0.getRegion()
  let ok = region.canProvideSupport(a1.neighbor(Facing.OPPOSITE_FACING[int(a2)]), a2, BlockSupportType(0))
  if a2 == 0 or not ok:
    for face in FacingPlane.HORIZONTAL:
      if region.canProvideSupport(a1.relative(Facing.OPPOSITE_FACING[int(face)], 1), face, BlockSupportType(0)):
        return int32(TorchBlock.DATA_FROM_FACING[int(face)])
    return 5
  int32(TorchBlock.DATA_FROM_FACING[int(a2)])

proc onPlace(self: TorchBlock, a0: BlockSource, a1: BlockPos) {.impl: "torchblock_onPlace".} =
  if stateGet(self.getBlockState(BlockStateBlockStates(0xf)), a0.getData(a1)) == 0:
    var data = 0'u8
    if a0.canProvideSupport(BlockPos(x: a1.x - 1, y: a1.y, z: a1.z), 5, BlockSupportType(0)):
      data = 1
    elif a0.canProvideSupport(BlockPos(x: a1.x + 1, y: a1.y, z: a1.z), 4, BlockSupportType(0)):
      data = 2
    elif a0.canProvideSupport(BlockPos(x: a1.x, y: a1.y, z: a1.z - 1), 3, BlockSupportType(0)):
      data = 3
    elif a0.canProvideSupport(BlockPos(x: a1.x, y: a1.y, z: a1.z + 1), 2, BlockSupportType(0)):
      data = 4
    elif a0.canProvideSupport(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z), 1, BlockSupportType(0)):
      data = 5
    if data != 0:
      discard a0.setBlockAndData(a1, self.blockId, data, 3, nil)
  discard self.checkCanSurvive(a0, a1)

proc getDirection(self: TorchBlock, a0: uint8): uint32 {.impl: "torchblock_getDirection".} =
  stateGet(self.getBlockState(BlockStateBlockStates(0xf)), a0)

proc checkCanSurvive(self: TorchBlock, region: BlockSource, pos: BlockPos): bool {.impl: "torchblock_checkCanSurvive".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0xf)), region.getData(pos))
  let facing = if v < 6: int(TorchBlock.FACING_FROM_DATA[v]) else: 0
  let support = pos.neighbor(Facing.OPPOSITE_FACING[facing])
  let chunk = region.getChunk(initChunkPos(support))
  if not chunk.isNil:
    if not self.mayPlace(region, pos):
      let fb = region.getBlockAndData(pos)
      if fb.id.value == self.blockId.value:
        self.spawnResources(region, pos, int32(fb.data), 1'f32, 0)
        discard region.setBlock(pos, BlockID.AIR, 3)
      return false
  true

proc neighborChanged(self: TorchBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "torchblock_neighborChanged".} =
  discard self.checkDoPop(a0, a1)

proc checkDoPop(self: TorchBlock, region: BlockSource, pos: BlockPos): bool {.impl: "torchblock_checkDoPop".} =
  if self.checkCanSurvive(region, pos):
    let v = stateGet(self.getBlockState(BlockStateBlockStates(0xf)), region.getData(pos))
    let facing = if v < 6: TorchBlock.FACING_FROM_DATA[v] else: 0'i8
    let support = pos.neighbor(Facing.OPPOSITE_FACING[int(facing)])
    if not region.canProvideSupport(support, facing, BlockSupportType(0)):
      self.spawnResources(region, pos, int32(region.getData(pos)), 1'f32, 0)
      discard region.setBlock(pos, BlockID.AIR, 3)
  true

proc getVisualShape(self: TorchBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "torchblock_getVisualShape".} =
  case stateGet(self.getBlockState(BlockStateBlockStates(0xf)), region.getData(pos))
  of 1: bufferAABB.set(0'f32, 0.2'f32, 0.35'f32, 0.3'f32, 0.8'f32, 0.65'f32)
  of 2: bufferAABB.set(0.7'f32, 0.2'f32, 0.35'f32, 1'f32, 0.8'f32, 0.65'f32)
  of 3: bufferAABB.set(0.35'f32, 0.2'f32, 0'f32, 0.65'f32, 0.8'f32, 0.3'f32)
  of 4: bufferAABB.set(0.35'f32, 0.2'f32, 0.7'f32, 0.65'f32, 0.8'f32, 1'f32)
  else: bufferAABB.set(0.4'f32, 0'f32, 0.4'f32, 0.6'f32, 0.6'f32, 0.6'f32)
  bufferAABB

proc flameParticlePos(self: TorchBlock, pos: BlockPos, a1: uint8): Vec3 {.impl: "torchblock_flameParticlePos".} =
  let v = initVec3(pos)
  case a1
  of 1: Vec3(x: v.x + 0.22999999'f32, y: v.y + 0.91999996'f32, z: 0.5'f32 + v.z)
  of 2: Vec3(x: v.x + 0.77'f32, y: v.y + 0.91999996'f32, z: 0.5'f32 + v.z)
  of 3: Vec3(x: v.x + 0.5'f32, y: v.y + 0.91999996'f32, z: v.z + 0.22999999'f32)
  of 4: Vec3(x: v.x + 0.5'f32, y: v.y + 0.91999996'f32, z: v.z + 0.77'f32)
  else: Vec3(x: v.x + 0.5'f32, y: v.y + 0.7'f32, z: 0.5'f32 + v.z)

proc animateTick(self: TorchBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "torchblock_animateTick".} =
  let level = a0.getLevel2()
  let data = a0.getData(a1)
  let v = initVec3(a1)
  var x = v.x + 0.5'f32
  var oy = 0.91999996'f32
  var oz = 0.5'f32
  case data
  of 1: x = v.x + 0.22999999'f32
  of 2: x = v.x + 0.77'f32
  of 3: oz = 0.22999999'f32
  of 4: oz = 0.77'f32
  else: oy = 0.7'f32
  let p = Vec3(x: x, y: v.y + oy, z: oz + v.z)
  discard level.addParticle(ParticleType(4), p, Vec3(x: 0'f32, y: 0'f32, z: 0'f32), 0)
  discard level.addParticle(ParticleType(7), p, Vec3(x: 0'f32, y: 0'f32, z: 0'f32), 0)

proc canBeSilkTouched(self: TorchBlock): bool {.impl: "torchblock_canBeSilkTouched".} =
  false

proc destruct(self: TorchBlock) {.impl: "torchblock_destruct".} =
  Block_destruct(self)
