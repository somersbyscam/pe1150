import api
import game/blocks/blockstypes

proc construct(self: CactusBlock, name: string, id: int32) {.impl: "cactusblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x16)))
  Block_setTicking(self, true)
  self.setSolid(false)
  self.setPushesOutItems(true)
  let off = Block.SIZE_OFFSET
  self.setVisualShape(Vec3(x: off, y: off, z: off), Vec3(x: 1'f32 - off, y: 1'f32 - off, z: 1'f32 - off))
  self.properties = BlockProperty(0x2000000)

proc tick(self: CactusBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "cactusblock_tick".} =
  let above = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
  if region.isEmptyBlock(above):
    var height = 0'i32
    var k = -1'i32
    while true:
      let id = region.getBlockID(BlockPos(x: pos.x, y: pos.y + k, z: pos.z))
      inc height
      dec k
      if id.value != self.blockId.value:
        break
    if height < 3:
      let age = int32(blockStateValue(self.getBlockState(BlockStateBlockStates(1)), region.getData(pos)))
      if age < 10:
        discard region.setBlockAndData(pos.x, pos.y, pos.z, self.blockId, uint8((age + 1) and 0xff), 4)
      else:
        discard region.setBlock(above, self.blockId, 3)
        discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: 0), 4, nil)
        self.neighborChanged(region, above, above)

proc getAABB(self: CactusBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "cactusblock_getAABB".} =
  bufferAABB.set(Vec3(x: float32(pos.x) + 0.0625'f32, y: float32(pos.y), z: float32(pos.z) + 0.0625'f32),
    Vec3(x: float32(pos.x + 1) + -0.0625'f32, y: float32(pos.y + 1) + -0.0625'f32, z: float32(pos.z + 1) + -0.0625'f32))
  bufferAABB

proc mayPlace(self: CactusBlock, region: BlockSource, pos: BlockPos): bool {.impl: "cactusblock_mayPlace".} =
  if not Block_mayPlace(self, region, pos):
    return false
  self.canSurvive(region, pos)

proc onGraphicsModeChanged(self: CactusBlock, a0: bool, fancy: bool, a2: bool) {.impl: "cactusblock_onGraphicsModeChanged".} =
  Block_onGraphicsModeChanged(self, a0, fancy, a2)
  self.renderLayer = BlockRenderLayer(int32(not a0) + 5)

proc neighborChanged(self: CactusBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "cactusblock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    self.spawnResources(region, pos, int32(region.getData(pos)), 1'f32, 0)
    discard region.setBlock(pos, BlockID(value: 0), 3)

proc checkAlive(self: CactusBlock, region: BlockSource, pos: BlockPos) {.impl: "cactusblock_checkAlive".} =
  if not self.canSurvive(region, pos):
    self.spawnResources(region, pos, int32(region.getData(pos)), 1'f32, 0)
    discard region.setBlock(pos, BlockID(value: 0), 3)

proc canSurvive(self: CactusBlock, region: BlockSource, pos: BlockPos): bool {.impl: "cactusblock_canSurvive".} =
  if region.getMaterial(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)).isSolid() or
      region.getMaterial(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)).isSolid() or
      region.getMaterial(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)).isSolid() or
      region.getMaterial(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)).isSolid():
    return false
  let id = region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  id.value == Block.mCactus.blockId.value or id.value == Block.mSand.blockId.value

proc entityInside(self: CactusBlock, region: BlockSource, pos: BlockPos, entity: Entity) {.impl: "cactusblock_entityInside".} =
  entity.insideBlockId = region.getBlockID(pos)

proc onPlace(self: CactusBlock, region: BlockSource, pos: BlockPos) {.impl: "cactusblock_onPlace".} =
  if not self.canSurvive(region, pos):
    self.spawnResources(region, pos, int32(region.getData(pos)), 1'f32, 0)
    discard region.setBlock(pos, BlockID(value: 0), 3)
proc canBeSilkTouched(self: CactusBlock): bool {.impl: "cactusblock_canBeSilkTouched".} =
  false

proc destruct(self: CactusBlock) {.impl: "cactusblock_destruct".} =
  Block_destruct(self)
