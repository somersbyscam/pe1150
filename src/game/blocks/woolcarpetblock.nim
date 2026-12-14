import api

proc construct(self: WoolCarpetBlock, name: string, id: int32) {.impl: "woolcarpetblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x1d)))
  Block_setVisualShape(self, Vec3.ZERO, Vec3(x: 1'f32, y: 0.0625'f32, z: 1'f32))
  self.setTicking(true)
  self.setSolid(false)
  self.thickness = cast[float32](0x3d8f5c29'u32)
  Block.mTranslucency[id] = cast[float32](0x3f63d70a'u32)
  self.properties = BlockProperty(0x10100)

proc getVisualShape(self: WoolCarpetBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "woolcarpetblock_getVisualShape".} =
  bufferAABB.set(Vec3.ZERO, Vec3(x: 1'f32, y: 0.0625'f32, z: 1'f32))
  bufferAABB

proc mayPlace(self: WoolCarpetBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "woolcarpetblock_mayPlace".} =
  if not Block_mayPlace(self, a0, a1):
    return false
  self.canSurvive(a0, a1)

proc onPlace(self: WoolCarpetBlock, a0: BlockSource, a1: BlockPos) {.impl: "woolcarpetblock_onPlace".} =
  if self.canSurvive(a0, a1):
    Block_onPlace(self, a0, a1)

proc neighborChanged(self: WoolCarpetBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "woolcarpetblock_neighborChanged".} =
  discard self.canSurvive(a0, a1)

proc canSurvive(self: WoolCarpetBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "woolcarpetblock_canSurvive".} =
  if not a0.isEmptyBlock(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z)):
    return true
  if a0.getBlockID(a1).value == self.blockId.value:
    self.spawnResources(a0, a1, int32(a0.getData(a1)), 1'f32, 0)
    discard a0.removeBlock(a1.x, a1.y, a1.z)
  false

proc shouldRenderFace(self: WoolCarpetBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: AABB): bool {.impl: "woolcarpetblock_shouldRenderFace".} =
  if a2 == 1:
    return true
  Block_shouldRenderFace(self, a0, a1, a2, a3)

proc getSpawnResourcesAuxValue(self: WoolCarpetBlock, aux: uint8): uint8 {.impl: "woolcarpetblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc getMapColor(self: WoolCarpetBlock, region: BlockSource, pos: BlockPos): Color {.impl: "woolcarpetblock_getMapColor".} =
  Block.mWool.getMapColor(region, pos)

proc checkIsPathable(self: WoolCarpetBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "woolcarpetblock_checkIsPathable".} =
  true

proc getBlockDataForItemAuxValue(T: typedesc[WoolCarpetBlock], a0: int32): uint32 {.impl: "woolcarpetblock_getBlockDataForItemAuxValue".} =
  cast[uint32](not a0) and 0xf

proc destruct(self: WoolCarpetBlock) {.impl: "woolcarpetblock_destruct".} =
  Block_destruct(self)
