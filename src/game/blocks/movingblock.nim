import api

proc construct(self: MovingBlock, name: string, id: int32) {.impl: "movingblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(3)))
  self.setSolid(false)
  self.setVisualShape(Vec3(x: 0, y: 0, z: 0), Vec3(x: 0, y: 0, z: 0))
  self.renderLayer = BlockRenderLayer(6)
  self.blockEntityType = BlockEntityType(0x13)
  self.properties = BlockProperty(0x1000000)

proc onFallOn(self: MovingBlock, a0: BlockSource, a1: BlockPos, a2: Entity, a3: float32) {.impl: "movingblock_onFallOn".} =
  let be = a0.getBlockEntity(a1)
  if be.isNil:
    Block_onFallOn(self, a0, a1, a2, a3)
    return
  let fb = MovingBlockEntity(be).getBlock()
  if fb.id.value == Block.mMovingBlock.blockId.value:
    Block_onFallOn(self, a0, a1, a2, a3)
    return
  fb.getBlock().onFallOn(a0, a1, a2, a3)

proc canBeSilkTouched(self: MovingBlock): bool {.impl: "movingblock_canBeSilkTouched".} =
  false

proc asItemInstance(self: MovingBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "movingblock_asItemInstance".} =
  initItemInstance()

proc getVisualShape(self: MovingBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "movingblock_getVisualShape".} =
  let be = region.getBlockEntity(pos)
  if not be.isNil:
    let fb = MovingBlockEntity(be).getBlock()
    if fb.id.value != Block.mMovingBlock.blockId.value:
      bufferAABB = Block.mBlocks[fb.id.value].getVisualShape(fb.data, bufferAABB, isClipping)
      bufferAABB.move(MovingBlockEntity(be).getDrawPos(region, 1'f32))
      return bufferAABB
  Block_getVisualShape(self, 0'u8, bufferAABB, isClipping)

proc destruct(self: MovingBlock) {.impl: "movingblock_destruct".} =
  Block_destruct(self)
