import api
import game/worldgen/worldgentypes

proc construct(self: HellSpringFeature, blockId: BlockID, insideRock: bool) {.impl: "hellspringfeature_construct".} =
  construct(Feature(self), nil)
  self.blockId = blockId
  self.insideRock = insideRock

proc place(self: HellSpringFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "hellspringfeature_place".} =
  let rock = Block.mNetherrack.blockId.value
  if region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value != rock:
    return false
  if not region.getMaterial(pos).isType(MaterialType(0)) and region.getBlockID(pos).value != rock:
    return false
  let around = [BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), BlockPos(x: pos.x + 1, y: pos.y, z: pos.z),
    BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), BlockPos(x: pos.x, y: pos.y, z: pos.z + 1),
    BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)]
  var solid = 0
  for q in around:
    if region.getBlockID(q).value == rock: inc solid
  var holes = 0
  for q in around:
    if region.isEmptyBlock(q): inc holes
  if solid == 5 or (solid == 4 and not self.insideRock and holes == 1):
    discard self.setBlockAndData(region, pos, FullBlock(id: self.blockId, data: 0))
  true

proc destruct(self: HellSpringFeature) {.impl: "hellspringfeature_destruct".} =
  discard
