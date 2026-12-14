import api

proc addMoved(self: ThinFenceBlock, v: Vec3, x0, y0, z0, x1, y1, z1: float32, test: ptr AABB, shapes: var seq[AABB]) =
  var box = initAABB()
  box.set(x0, y0, z0, x1, y1, z1)
  box.move(v.x, v.y, v.z)
  discard self.addAABB(box, test, shapes)

proc construct(self: ThinFenceBlock, name: string, id: int32, a2: Material, a3: bool) {.impl: "thinfenceblock_construct".} =
  construct(Block(self), name, id, a2)
  self.unk27c = a3
  self.setSolid(false)
  self.properties = BlockProperty(0)
  self.renderLayer = BlockRenderLayer(6)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getResource(self: ThinFenceBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "thinfenceblock_getResource".} =
  if not self.unk27c:
    return 0
  Block_getResource(self, a0, a1, a2)

proc shouldRenderFace(self: ThinFenceBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: AABB): bool {.impl: "thinfenceblock_shouldRenderFace".} =
  if a0.getBlockID(a1).value == self.blockId.value:
    return false
  Block_shouldRenderFace(self, a0, a1, a2, a3)

proc addAABBs(self: ThinFenceBlock, a0: BlockSource, a1: BlockPos, a2: ptr AABB, a3: var seq[AABB]) {.impl: "thinfenceblock_addAABBs".} =
  let north = self.attachsTo(int32(a0.getBlockID(BlockPos(x: a1.x, y: a1.y, z: a1.z - 1)).value))
  let south = self.attachsTo(int32(a0.getBlockID(BlockPos(x: a1.x, y: a1.y, z: a1.z + 1)).value))
  let west = self.attachsTo(int32(a0.getBlockID(BlockPos(x: a1.x - 1, y: a1.y, z: a1.z)).value))
  let east = self.attachsTo(int32(a0.getBlockID(BlockPos(x: a1.x + 1, y: a1.y, z: a1.z)).value))
  let v = initVec3(a1)
  if (not west or not east) and (west or east or north or south):
    if west and not east:
      self.addMoved(v, 0'f32, 0'f32, 0.4375'f32, 0.5'f32, 1'f32, 0.5625'f32, a2, a3)
    elif east and not west:
      self.addMoved(v, 0.5'f32, 0'f32, 0.4375'f32, 1'f32, 1'f32, 0.5625'f32, a2, a3)
  else:
    self.addMoved(v, 0'f32, 0'f32, 0.4375'f32, 1'f32, 1'f32, 0.5625'f32, a2, a3)
  var z0 = 0'f32
  var z1 = 1'f32
  if not ((north and south) or (not west and not east and not north and not south)):
    if south or not north:
      if north or not south:
        return
      z0 = 0.5'f32
    else:
      z1 = 0.5'f32
  self.addMoved(v, 0.4375'f32, 0'f32, z0, 0.5625'f32, 1'f32, z1, a2, a3)

proc attachsTo(self: ThinFenceBlock, a0: int32): bool {.impl: "thinfenceblock_attachsTo".} =
  if Block.mSolid[a0]:
    return true
  for blk in [Block.mIronFence, Block.mGlassPane, Block.mGlass, Block.mStainedGlass, Block.mStainedGlassPane]:
    if int32(blk.blockId.value) == a0:
      return true
  false

proc addCollisionShapes(self: ThinFenceBlock, a0: BlockSource, a1: BlockPos, a2: ptr AABB, a3: var seq[AABB], a4: Entity): bool {.impl: "thinfenceblock_addCollisionShapes".} =
  self.addAABBs(a0, a1, a2, a3)
  true

proc getVisualShape(self: ThinFenceBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "thinfenceblock_getVisualShape".} =
  let north = self.attachsTo(int32(region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)).value))
  let south = self.attachsTo(int32(region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)).value))
  let west = self.attachsTo(int32(region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)).value))
  let east = self.attachsTo(int32(region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)).value))
  let any = west or east or north or south
  var x0 = 0'f32
  var x1 = 1'f32
  if not (west and east) and any:
    if west:
      x0 = if east: 0.4375'f32 else: 0'f32
      x1 = 0.5625'f32
    else:
      x1 = if east: 1'f32 else: 0.5625'f32
      x0 = 0.4375'f32
  var z0 = 0'f32
  var z1 = 1'f32
  if not (north and south) and any:
    if north:
      z0 = if south: 0.4375'f32 else: 0'f32
      z1 = 0.5625'f32
    else:
      z1 = if south: 1'f32 else: 0.5625'f32
      z0 = 0.4375'f32
  bufferAABB.set(x0, 0'f32, z0, x1, 1'f32, z1)
  bufferAABB

proc buildDescriptionName(self: ThinFenceBlock, aux: uint8): string {.impl: "thinfenceblock_buildDescriptionName".} =
  if self.blockId.value == Block.mStainedGlassPane.blockId.value:
    return Block.mGlassPane.buildDescriptionName(aux)
  Block_buildDescriptionName(self, aux)

proc asItemInstance(self: ThinFenceBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "thinfenceblock_asItemInstance".} =
  if self.blockId.value == Block.mStainedGlassPane.blockId.value:
    return initItemInstance(Block.mGlassPane)
  Block_asItemInstance(self, region, pos, aux)

proc getSilkTouchItemInstance(self: ThinFenceBlock, a0: uint8): ItemInstance {.impl: "thinfenceblock_getSilkTouchItemInstance".} =
  if self.blockId.value == Block.mStainedGlassPane.blockId.value:
    return initItemInstance(Block.mGlassPane)
  Block_getSilkTouchItemInstance(self, a0)

proc destruct(self: ThinFenceBlock) {.impl: "thinfenceblock_destruct".} =
  Block_destruct(self)
