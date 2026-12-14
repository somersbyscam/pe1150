import api
import game/blocks/blockstypes

proc construct(self: GrassPathBlock, name: string, id: int32) {.impl: "grasspathblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(1)))
  Block_setVisualShape(self, Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.9375'f32, z: 1'f32))
  discard self.setLightBlock(Brightness.MAX)
  self.setSolid(false)
  self.properties = BlockProperty(0)

proc getAABB(self: GrassPathBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "grasspathblock_getAABB".} =
  bufferAABB.set(0'f32, 0'f32, 0'f32, 1'f32, 1'f32, 1'f32)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc neighborChanged(self: GrassPathBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "grasspathblock_neighborChanged".} =
  Block_neighborChanged(self, region, pos, neighborPos)
  if region.getMaterial(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).isSolid():
    discard region.setBlock(pos, Block.mDirt.blockId, 3)

proc getResource(self: GrassPathBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "grasspathblock_getResource".} =
  Block.mDirt.getResource(random, 0, bonusLevel)

proc destruct(self: GrassPathBlock) {.impl: "grasspathblock_destruct".} =
  Block_destruct(self)
