import api
import game/blocks/blockstypes

proc construct(self: DeadBush, name: string, id: int32) {.impl: "deadbush_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(9)))
  self.renderLayer = BlockRenderLayer(6)

proc mayPlaceOn(self: DeadBush, other: Block): bool {.impl: "deadbush_mayPlaceOn".} =
  other.isType(Block.mSand) or other.isType(Block.mHardenedClay) or other.isType(Block.mStainedClay) or other.isType(Block.mPodzol)

proc getResource(self: DeadBush, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "deadbush_getResource".} =
  int32(Item.mStick.id)

proc getResourceCount(self: DeadBush, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "deadbush_getResourceCount".} =
  int32(random.genrand_int32() mod 3)

proc playerDestroy(self: DeadBush, player: Player, pos: BlockPos, aux: int32) {.impl: "deadbush_playerDestroy".} =
  if not player.getLevel().isClientSide():
    let item = player.getSelectedItem()
    if item[].valid and item[].item != nil and not item[].isNull():
      if item[].getId() == int32(Item.mShears.id):
        discard self.popResource(player.getRegion(), pos, initItemInstance(Block.mDeadBush, 1, aux))
        return
  Block_playerDestroy(self, player, pos, aux)

proc destruct(self: DeadBush) {.impl: "deadbush_destruct".} =
  Block_destruct(self)
