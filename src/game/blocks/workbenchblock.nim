import api

proc construct(self: WorkbenchBlock, name: string, id: int32) {.impl: "workbenchblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(2)))

proc use(self: WorkbenchBlock, player: Player, pos: BlockPos): bool {.impl: "workbenchblock_use".} =
  player.startCrafting(pos, true)
  true

proc isCraftingBlock(self: WorkbenchBlock): bool {.impl: "workbenchblock_isCraftingBlock".} =
  true

proc destruct(self: WorkbenchBlock) {.impl: "workbenchblock_destruct".} =
  Block_destruct(self)
