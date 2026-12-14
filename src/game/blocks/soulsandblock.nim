import api

proc construct(self: SoulSandBlock, name: string, id: int32) {.impl: "soulsandblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xe)))

proc getAABB(self: SoulSandBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "soulsandblock_getAABB".} =
  bufferAABB.set(float32(pos.x), float32(pos.y), float32(pos.z), float32(pos.x) + 1'f32, 0.875'f32 + float32(pos.y), 1'f32 + float32(pos.z))
  bufferAABB

proc entityInside(self: SoulSandBlock, a0: BlockSource, a1: BlockPos, a2: Entity) {.impl: "soulsandblock_entityInside".} =
  a2.velocity.x = a2.velocity.x * 0.4'f32
  a2.velocity.z = 0.4'f32 * a2.velocity.z

proc checkIsPathable(self: SoulSandBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "soulsandblock_checkIsPathable".} =
  let id = entity.getRegion().getBlockID(BlockPos(x: pathPos.x, y: pathPos.y + 1, z: pathPos.z))
  if id.value == BlockID.AIR.value:
    return true
  not self.material.getBlocksMotion()

proc destruct(self: SoulSandBlock) {.impl: "soulsandblock_destruct".} =
  Block_destruct(self)
