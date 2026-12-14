import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: PistonArmBlock, name: string, id: int32) {.impl: "pistonarmblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x20)))
  self.unk27c = [0'i32, 0, 0]
  self.setSolid(false)
  self.setVisualShape(Vec3.ZERO, Vec3.ONE)
  self.properties = BlockProperty(0x1400000)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc neighborChanged(self: PistonArmBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "pistonarmblock_neighborChanged".} =
  var other = BlockPos(x: 0, y: 0, z: 0)
  if self.getSecondPart(a0, a1, other):
    if a0.getBlockEntity(other).isNil:
      discard a0.setBlock(a1, BlockID(value: Block.mAir.blockId.value), 3)

proc getCollisionShape(self: PistonArmBlock, a0: var AABB, a1: BlockSource, a2: BlockPos, a3: Entity): bool {.impl: "pistonarmblock_getCollisionShape".} =
  false

proc armBox(x0, y0, z0, x1, y1, z1: float32): AABB =
  initAABB(Vec3(x: x0, y: y0, z: z0), Vec3(x: x1, y: y1, z: z1))

proc addCollisionShapes(self: PistonArmBlock, a0: BlockSource, a1: BlockPos, a2: ptr AABB, a3: var seq[AABB], a4: Entity): bool {.impl: "pistonarmblock_addCollisionShapes".} =
  let headBoxes = [
    armBox(0.3125'f32, 0.75'f32, 0.3125'f32, 0.6875'f32, 1.25'f32, 0.6875'f32),
    armBox(0.3125'f32, -0.25'f32, 0.3125'f32, 0.6875'f32, 0.25'f32, 0.6875'f32),
    armBox(0.3125'f32, 0.3125'f32, -0.25'f32, 0.6875'f32, 0.6875'f32, 0.25'f32),
    armBox(0.3125'f32, 0.3125'f32, 0.75'f32, 0.6875'f32, 0.6875'f32, 1.25'f32),
    armBox(-0.25'f32, 0.3125'f32, 0.3125'f32, 0.25'f32, 0.6875'f32, 0.6875'f32),
    armBox(0.75'f32, 0.3125'f32, 0.3125'f32, 1.25'f32, 0.6875'f32, 0.6875'f32)]
  let rodBoxes = [
    armBox(0.375'f32, 0.25'f32, 0.375'f32, 0.625'f32, 0.75'f32, 0.625'f32),
    armBox(0.375'f32, 0.25'f32, 0.375'f32, 0.625'f32, 0.75'f32, 0.625'f32),
    armBox(0.375'f32, 0.375'f32, 0.25'f32, 0.625'f32, 0.625'f32, 0.75'f32),
    armBox(0.375'f32, 0.375'f32, 0.25'f32, 0.625'f32, 0.625'f32, 0.75'f32),
    armBox(0.25'f32, 0.375'f32, 0.375'f32, 0.75'f32, 0.625'f32, 0.625'f32),
    armBox(0.25'f32, 0.375'f32, 0.375'f32, 0.75'f32, 0.625'f32, 0.625'f32)]
  let baseBoxes = [
    armBox(0'f32, 0'f32, 0'f32, 1'f32, 0.25'f32, 1'f32),
    armBox(0'f32, 0.75'f32, 0'f32, 1'f32, 1'f32, 1'f32),
    armBox(0'f32, 0'f32, 0.75'f32, 1'f32, 1'f32, 1'f32),
    armBox(0'f32, 0'f32, 0'f32, 1'f32, 1'f32, 0.25'f32),
    armBox(0.75'f32, 0'f32, 0'f32, 1'f32, 1'f32, 1'f32),
    armBox(0'f32, 0'f32, 0'f32, 0.25'f32, 1'f32, 1'f32)]
  let data = a0.getData(a1)
  let face = int32(cast[int8](stateGet(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), data) and 0xff))
  if face < 0 or face > 5:
    return false
  var other = BlockPos(x: 0, y: 0, z: 0)
  if not self.getSecondPart(a0, a1, other):
    return false
  let be = a0.getBlockEntity(other)
  if be.isNil:
    return false
  let base = initVec3(other)
  let off = initVec3(PistonBlock.ARM_DIRECTION_OFFSETS[face])
  let progress = PistonBlockEntity(be).getProgress(1'f32)
  let v = Vec3(x: off.x * progress + base.x, y: off.y * progress + base.y, z: progress * off.z + base.z)
  discard self.addAABB(headBoxes[face].translated(v), a2, a3)
  discard self.addAABB(rodBoxes[face].translated(v), a2, a3)
  discard self.addAABB(baseBoxes[face].translated(v), a2, a3)
  true

proc canProvideSupport(self: PistonArmBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: BlockSupportType): bool {.impl: "pistonarmblock_canProvideSupport".} =
  let data = a0.getData(a1)
  var v = stateGet(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), data)
  if 1'u32 < (v and 0xff):
    v = uint32(uint8(Facing.OPPOSITE_FACING[int(cast[int8](v and 0xff))]))
  (v and 0xff) == uint32(cast[uint8](a2))

proc canBeSilkTouched(self: PistonArmBlock): bool {.impl: "pistonarmblock_canBeSilkTouched".} =
  false

proc asItemInstance(self: PistonArmBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "pistonarmblock_asItemInstance".} =
  if not region.hasChunksAt(pos, 1):
    return initItemInstance()
  let data = region.getData(pos)
  let face = int32(cast[int8](stateGet(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), data) and 0xff))
  if face < 0 or face > 5:
    return initItemInstance()
  let off = PistonBlock.ARM_DIRECTION_OFFSETS[face]
  let other = BlockPos(x: pos.x - off.x, y: pos.y - off.y, z: pos.z - off.z)
  region.getBlock(other).asItemInstance(region, pos, aux)

proc spawnResources(self: PistonArmBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: float32, a4: int32) {.impl: "pistonarmblock_spawnResources".} =
  discard

proc getSecondPart(self: PistonArmBlock, region: BlockSource, pos: BlockPos, outPos: var BlockPos): bool {.impl: "pistonarmblock_getSecondPart".} =
  if not region.hasChunksAt(pos, 1):
    return false
  let data = region.getData(pos)
  let face = int32(cast[int8](stateGet(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), data) and 0xff))
  if face < 0 or face > 5:
    return true
  let off = PistonBlock.ARM_DIRECTION_OFFSETS[face]
  outPos = BlockPos(x: pos.x - off.x, y: pos.y - off.y, z: pos.z - off.z)
  true

proc destruct(self: PistonArmBlock) {.impl: "pistonarmblock_destruct".} =
  Block_destruct(self)

proc breaksFallingBlocks(self: PistonArmBlock, a0: int32): bool {.impl: "pistonarmblock_breaksFallingBlocks".} =
  false
