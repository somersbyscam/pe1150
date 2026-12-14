import api
import game/blocks/blockstypes

proc construct(self: HayBlockBlock, name: string, id: int32) {.impl: "hayblockblock_construct".} =
  construct(RotatedPillarBlock(self), name, id, Material.getMaterial(MaterialType(1)))

proc destruct(self: HayBlockBlock) {.impl: "hayblockblock_destruct".} =
  Block_destruct(self)
