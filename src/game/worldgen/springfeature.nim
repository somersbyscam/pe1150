import api
import game/worldgen/worldgentypes

proc construct(self: SpringFeature, blockId: BlockID) {.impl: "springfeature_construct".} =
  construct(Feature(self), nil)
  self.blockId = blockId

proc place(self: SpringFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "springfeature_place".} =
  let stone = Block.mStone.blockId.value
  if region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value != stone:
    return false
  if region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value != stone:
    return false
  if region.getBlockID(pos).value != 0 and region.getBlockID(pos).value != stone:
    return false
  var rock = 0
  if region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)).value == stone: inc rock
  if region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)).value == stone: inc rock
  if region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)).value == stone: inc rock
  if region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)).value == stone: inc rock
  var holes = 0
  if region.isEmptyBlock(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)): inc holes
  if region.isEmptyBlock(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)): inc holes
  if region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)): inc holes
  if region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)): inc holes
  if rock == 3 and holes == 1:
    if self.setBlockAndData(region, pos, FullBlock(id: self.blockId, data: 0)):
      Block.mBlocks[self.blockId.value].tick(region, pos, random)
  true

proc destruct(self: SpringFeature) {.impl: "springfeature_destruct".} =
  discard
