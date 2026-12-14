import api
import game/blocks/blockstypes

proc construct(self: LadderBlock, name: string, id: int32) {.impl: "ladderblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xf)))
  self.setSolid(false)
  self.properties = BlockProperty(0x2000000)
  self.renderLayer = BlockRenderLayer(6)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getAABB(self: LadderBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "ladderblock_getAABB".} =
  var data = aux
  if data == 0:
    data = int32(region.getData(pos))
  discard self.getVisualShape(uint8(data and 0xff), bufferAABB, isClipping)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc getVisualShape(self: LadderBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "ladderblock_getVisualShape".} =
  case aux
  of 2:
    bufferAABB.set(Vec3(x: 0, y: 0, z: 0.8125'f32), Vec3(x: 1'f32, y: 1'f32, z: 1'f32))
  of 3:
    bufferAABB.set(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 1'f32, z: 0.1875'f32))
  of 4:
    bufferAABB.set(Vec3(x: 0.8125'f32, y: 0, z: 0), Vec3(x: 1'f32, y: 1'f32, z: 1'f32))
  of 5:
    bufferAABB.set(Vec3(x: 0, y: 0, z: 0), Vec3(x: 0.1875'f32, y: 1'f32, z: 1'f32))
  else:
    discard
  bufferAABB

proc getVisualShape(self: LadderBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "ladderblock_getVisualShapeV2".} =
  self.getVisualShape(region.getData(pos), bufferAABB, isClipping)

proc mayPlace(self: LadderBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "ladderblock_mayPlace".} =
  if uint8(face) < 2:
    return false
  for side in 2'i8 .. 5'i8:
    let blk = region.getBlock(pos.neighbor(side))
    if blk.getMaterial().isSolidBlocking() and (blk.hasProperty(BlockProperty(0x200000)) or blk.hasProperty(BlockProperty(0x100000))):
      return true
  false

proc getPlacementDataValue(self: LadderBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "ladderblock_getPlacementDataValue".} =
  let region = entity.getRegion()
  var support: BlockPos
  case face
  of 2:
    support = BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)
  of 3:
    support = BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)
  of 4:
    support = BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)
  of 5:
    support = BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)
  else:
    return 0
  if not region.isSolidBlockingBlock(support):
    return 0
  let st = self.getBlockState(BlockStateBlockStates(0xf))
  discard st.getMask()
  (int32(face) shl int32((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff

proc neighborChanged(self: LadderBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "ladderblock_neighborChanged".} =
  let facing = blockStateValue(self.getBlockState(BlockStateBlockStates(0xf)), region.getData(pos))
  var held = false
  case facing
  of 2:
    held = region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1))
  of 3:
    held = region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1))
  of 4:
    held = region.isSolidBlockingBlock(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z))
  of 5:
    held = region.isSolidBlockingBlock(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z))
  else:
    discard
  if not held:
    discard self.popResource(region, pos, initItemInstance(Block.mLadder))
    discard region.setBlock(pos, BlockID(value: 0), 3)
  Block_neighborChanged(self, region, pos, neighborPos)

proc getResourceCount(self: LadderBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "ladderblock_getResourceCount".} =
  1

proc canBeSilkTouched(self: LadderBlock): bool {.impl: "ladderblock_canBeSilkTouched".} =
  false

proc destruct(self: LadderBlock) {.impl: "ladderblock_destruct".} =
  Block_destruct(self)

proc isWaterBlocking(self: LadderBlock): bool {.impl: "ladderblock_isWaterBlocking".} =
  true
