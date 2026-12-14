import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: SignBlock, name: string, id: int32, a2: bool) {.impl: "signblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(2)))
  self.unk27c = a2
  Block_setVisualShape(self, Vec3(x: 0.25'f32, y: 0'f32, z: 0.25'f32), Vec3(x: 0.75'f32, y: 1'f32, z: 0.75'f32))
  self.setSolid(false)
  self.properties = BlockProperty(0x2008000)
  self.blockEntityType = BlockEntityType(4)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getVisualShape(self: SignBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "signblock_getVisualShape".} =
  self.getShape(int32(stateGet(self.getBlockState(BlockStateBlockStates(0xf)), region.getData(pos))), bufferAABB)
  bufferAABB

proc getShape(self: SignBlock, a0: int32, shape: var AABB) {.impl: "signblock_getShape".} =
  shape.set(0'f32, 0'f32, 0'f32, 1'f32, 1'f32, 1'f32)
  case a0
  of 2: shape.set(0'f32, 0.28125'f32, 0.875'f32, 1'f32, 0.78125'f32, 1'f32)
  of 3: shape.set(0'f32, 0.28125'f32, 0'f32, 1'f32, 0.78125'f32, 0.125'f32)
  of 4: shape.set(0.875'f32, 0.28125'f32, 0'f32, 1'f32, 0.78125'f32, 1'f32)
  of 5: shape.set(0'f32, 0.28125'f32, 0'f32, 0.125'f32, 0.78125'f32, 1'f32)
  else: discard

proc getFace(self: SignBlock, a0: uint8): uint32 {.impl: "signblock_getFace".} =
  stateGet(self.getBlockState(BlockStateBlockStates(0xf)), a0)

proc getAABB(self: SignBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "signblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  let data = region.getData(pos)
  if not self.unk27c:
    self.getShape(int32(stateGet(self.getBlockState(BlockStateBlockStates(0xf)), data)), bufferAABB)
  else:
    bufferAABB.set(Vec3.ZERO, Vec3.ONE)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc checkIsPathable(self: SignBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "signblock_checkIsPathable".} =
  true

proc getResource(self: SignBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "signblock_getResource".} =
  int32(Item.mSign.id)

proc asItemInstance(self: SignBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "signblock_asItemInstance".} =
  initItemInstance(Item.mSign)

proc neighborChanged(self: SignBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "signblock_neighborChanged".} =
  EntityBlock_neighborChanged(self, a0, a1, a2)
  var supported: bool
  if not self.unk27c:
    var support: BlockPos
    case stateGet(self.getBlockState(BlockStateBlockStates(0xf)), a0.getData(a1))
    of 2: support = BlockPos(x: a1.x, y: a1.y, z: a1.z + 1)
    of 3: support = BlockPos(x: a1.x, y: a1.y, z: a1.z - 1)
    of 4: support = BlockPos(x: a1.x + 1, y: a1.y, z: a1.z)
    of 5: support = BlockPos(x: a1.x - 1, y: a1.y, z: a1.z)
    else:
      supported = false
      support = a1
    if support != a1:
      supported = a0.getMaterial(support).isSolid()
  else:
    supported = a0.getMaterial(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z)).isSolid()
  if not supported:
    self.spawnResources(a0, a1, int32(a0.getData(a1)), 1'f32, 0)
    discard a0.setBlock(a1, BlockID.AIR, 3)

proc canBeSilkTouched(self: SignBlock): bool {.impl: "signblock_canBeSilkTouched".} =
  false

proc destruct(self: SignBlock) {.impl: "signblock_destruct".} =
  Block_destruct(self)

proc isWaterBlocking(self: SignBlock): bool {.impl: "signblock_isWaterBlocking".} =
  true
