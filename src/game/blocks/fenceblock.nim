import api
import game/blocks/blockstypes

proc construct(self: FenceBlock, name: string, id: int32, material: Material) {.impl: "fenceblock_construct".} =
  construct(Block(self), name, id, material)
  self.setSolid(false)
  self.properties = BlockProperty(0x400080)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getVisualShape(self: FenceBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "fenceblock_getVisualShape".} =
  let north = self.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1))
  let south = self.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1))
  let west = self.connectsTo(region, pos, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z))
  let east = self.connectsTo(region, pos, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z))
  let minZ = if north: 0'f32 else: 0.375'f32
  let maxZ = if south: 1'f32 else: 0.625'f32
  let minX = if west: 0'f32 else: 0.375'f32
  let maxX = if east: 1'f32 else: 0.625'f32
  bufferAABB.set(minX, 0'f32, minZ, maxX, 1'f32, maxZ)
  bufferAABB

proc connectsTo(self: FenceBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos): bool {.impl: "fenceblock_connectsTo".} =
  let blk = region.getBlock(neighborPos)
  if blk.getMaterial() == self.getMaterial() and blk.isFenceBlock():
    return true
  if blk.hasProperty(BlockProperty(0x10)):
    let v = blockStateValue(blk.getBlockState(BlockStateBlockStates(0xc)), region.getData(neighborPos)) or 2
    if pos.z == neighborPos.z and v == 2:
      return true
    return pos.x == neighborPos.x and v == 3
  if not blk.getMaterial().isSolidBlocking():
    return false
  if not blk.hasProperty(BlockProperty(0x200000)):
    return false
  not blk.getMaterial().isType(MaterialType(0x18))

proc getAABB(self: FenceBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "fenceblock_getAABB".} =
  let north = self.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1))
  let south = self.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1))
  let west = self.connectsTo(region, pos, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z))
  let east = self.connectsTo(region, pos, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z))
  let minZ = if north: 0'f32 else: 0.375'f32
  let maxZ = if south: 1'f32 else: 0.625'f32
  let minX = if west: 0'f32 else: 0.375'f32
  let maxX = if east: 1'f32 else: 0.625'f32
  let height = if isClipping: 1'f32 else: 1.5'f32
  bufferAABB.set(minX + float32(pos.x), float32(pos.y), minZ + float32(pos.z),
    maxX + float32(pos.x), height + float32(pos.y), maxZ + float32(pos.z))
  bufferAABB

proc addCollisionShapes(self: FenceBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB], entity: Entity): bool {.impl: "fenceblock_addCollisionShapes".} =
  let north = self.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1))
  let south = self.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1))
  let west = self.connectsTo(region, pos, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z))
  let east = self.connectsTo(region, pos, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z))
  let minZ = if north: 0'f32 else: 0.375'f32
  let maxZ = if south: 1'f32 else: 0.625'f32
  var box = initAABB()
  if north or south:
    box.set(0.375'f32 + float32(pos.x), float32(pos.y), float32(pos.z) + minZ,
      float32(pos.x) + 0.625'f32, 1.5'f32 + float32(pos.y), float32(pos.z) + maxZ)
    discard self.addAABB(box, intersectTestBox, shapes)
  let minX = if west: 0'f32 else: 0.375'f32
  let maxX = if east: 1'f32 else: 0.625'f32
  if west or east:
    box.set(float32(pos.x) + minX, float32(pos.y), float32(pos.z) + 0.375'f32,
      float32(pos.x) + maxX, 1.5'f32 + float32(pos.y), float32(pos.z) + 0.625'f32)
    discard self.addAABB(box, intersectTestBox, shapes)
  if not north and not south and not west and not east:
    box.set(minX + float32(pos.x), float32(pos.y), 0.375'f32 + float32(pos.z),
      maxX + float32(pos.x), 1.5'f32 + float32(pos.y), 0.625'f32 + float32(pos.z))
    discard self.addAABB(box, intersectTestBox, shapes)
  true

proc canProvideSupport(self: FenceBlock, region: BlockSource, pos: BlockPos, face: int8, supportType: BlockSupportType): bool {.impl: "fenceblock_canProvideSupport".} =
  face == 1 and (int32(supportType) or 2) == 2

proc getSpawnResourcesAuxValue(self: FenceBlock, aux: uint8): uint8 {.impl: "fenceblock_getSpawnResourcesAuxValue".} =
  aux

proc use(self: FenceBlock, player: Player, pos: BlockPos): bool {.impl: "fenceblock_use".} =
  if not player.getLevel().isClientSide():
    return LeadItem.bindPlayerMobs(player, pos.x, pos.y, pos.z)
  false

proc buildDescriptionName(self: FenceBlock, aux: uint8): string {.impl: "fenceblock_buildDescriptionName".} =
  const fenceNames = ["fence", "spruceFence", "birchFence", "jungleFence", "acaciaFence", "darkOakFence"]
  let v = blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  if v - 1 < 5:
    return I18n.get(Block.BLOCK_DESCRIPTION_PREFIX & fenceNames[int(v)] & ".name")
  I18n.get(self.descriptionId & ".name")

proc canBeSilkTouched(self: FenceBlock): bool {.impl: "fenceblock_canBeSilkTouched".} =
  false

proc destruct(self: FenceBlock) {.impl: "fenceblock_destruct".} =
  Block_destruct(self)

proc isFenceBlock(self: FenceBlock): bool {.impl: "fenceblock_isFenceBlock".} =
  true
