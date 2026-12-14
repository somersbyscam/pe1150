import api
import game/blocks/blockstypes

proc construct(self: EndPortalFrameBlock, name: string, id: int32) {.impl: "endportalframeblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.properties = BlockProperty(0x1400000)
  self.setVisualShape(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.8125'f32, z: 1'f32))
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc addAABBs(self: EndPortalFrameBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB]) {.impl: "endportalframeblock_addAABBs".} =
  var box = initAABB(0'f32, 0'f32, 0'f32, 1'f32, 0.8125'f32, 1'f32)
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  if stateBool(Block.mEndPortalFrame, 0xd, region.getData(pos)):
    box.set(0.3125'f32, 0.8125'f32, 0.3125'f32, 0.6875'f32, 1'f32, 0.6875'f32)
    discard self.addAABB(box, intersectTestBox, shapes)

proc hasEye(T: typedesc[EndPortalFrameBlock], aux: int32): bool {.impl: "endportalframeblock_hasEye".} =
  stateBool(Block.mEndPortalFrame, 0xd, uint8(aux and 0xff))

proc addCollisionShapes(self: EndPortalFrameBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB], entity: Entity): bool {.impl: "endportalframeblock_addCollisionShapes".} =
  self.addAABBs(region, pos, intersectTestBox, shapes)
  true

proc getPlacementDataValue(self: EndPortalFrameBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "endportalframeblock_getPlacementDataValue".} =
  let f = entity.getRotation().y * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  (i -% int32(f < float32(i))) and 3

proc getResource(self: EndPortalFrameBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "endportalframeblock_getResource".} =
  0

proc getResourceCount(self: EndPortalFrameBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "endportalframeblock_getResourceCount".} =
  0

proc onPlace(self: EndPortalFrameBlock, region: BlockSource, pos: BlockPos) {.impl: "endportalframeblock_onPlace".} =
  let full = region.getBlockAndData(pos)
  let st = Block.mEndPortalFrame.getBlockState(BlockStateBlockStates(0xc))
  let dir = Direction.DIRECTION_OPPOSITE[int(blockStateValue(st, full.data))]
  let d = uint8(not st.getMask() and uint32(full.data) and 0xff) or uint8((int32(dir) shl int32((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)
  discard region.setBlockAndData(pos, FullBlock(id: full.id, data: d), 3, nil)

proc use(self: EndPortalFrameBlock, player: Player, pos: BlockPos): bool {.impl: "endportalframeblock_use".} =
  let region = player.getRegion()
  let data = region.getData(pos)
  if stateBool(Block.mEndPortalFrame, 0xd, data):
    return false
  var item = initItemInstance(player.getSelectedItem()[])
  if not item.valid or item.item == nil:
    return false
  if item.isNull():
    return false
  if item.getId() != int32(Item.mEnderEye.id):
    return false
  discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: data or 4), 2, nil)
  player.useItem(item)
  player.setSelectedItem(item)
  var shape = initEndPortalShape(region, pos)
  if shape.isValid(region):
    EndPortalFrameBlock.createPortal(region, shape.origin)
  true

proc tryCreatePortal(T: typedesc[EndPortalFrameBlock], region: BlockSource, pos: BlockPos) {.impl: "endportalframeblock_tryCreatePortal".} =
  var shape = initEndPortalShape(region, pos)
  if shape.isValid(region):
    EndPortalFrameBlock.createPortal(region, shape.origin)

proc isInteractiveBlock(self: EndPortalFrameBlock): bool {.impl: "endportalframeblock_isInteractiveBlock".} =
  true

proc hasComparatorSignal(self: EndPortalFrameBlock): bool {.impl: "endportalframeblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: EndPortalFrameBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "endportalframeblock_getComparatorSignal".} =
  if stateBool(Block.mEndPortalFrame, 0xd, uint8(aux and 0xff)): Redstone.SIGNAL_MAX else: Redstone.SIGNAL_NONE

proc createPortal(T: typedesc[EndPortalFrameBlock], region: BlockSource, pos: BlockPos) {.impl: "endportalframeblock_createPortal".} =
  if int32(region.getLevel2().getLevelData().getGenerator()) != 0:
    let id = Block.mEndPortal.blockId
    for dx in -1'i32 .. 1'i32:
      for dz in -1'i32 .. 1'i32:
        discard region.setBlock(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz), id, 2)

proc asItemInstance(self: EndPortalFrameBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "endportalframeblock_asItemInstance".} =
  initItemInstance(Block.mEndPortalFrame)

proc getSilkTouchItemInstance(self: EndPortalFrameBlock, aux: uint8): ItemInstance {.impl: "endportalframeblock_getSilkTouchItemInstance".} =
  initItemInstance(Block.mEndPortalFrame)

proc destruct(self: EndPortalFrameBlock) {.impl: "endportalframeblock_destruct".} =
  Block_destruct(self)
