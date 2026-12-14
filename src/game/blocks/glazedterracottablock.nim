import api
import game/blocks/blockstypes

proc construct(self: GlazedTerracottaBlock, name: string, id: int32) {.impl: "glazedterracottablock_construct".} =
  construct(FaceDirectionalBlock(self), name, id, Material.getMaterial(MaterialType(3)))

proc getPlacementDataValue(self: GlazedTerracottaBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "glazedterracottablock_getPlacementDataValue".} =
  facingPlacementData(self, entity)

proc isValidAuxValue(self: GlazedTerracottaBlock, aux: int32): bool {.impl: "glazedterracottablock_isValidAuxValue".} =
  aux == 0

proc destruct(self: GlazedTerracottaBlock) {.impl: "glazedterracottablock_destruct".} =
  Block_destruct(self)
