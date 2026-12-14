import api

proc construct(self: StonecutterBlock, name: string, id: int32) {.impl: "stonecutterblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))

proc use(self: StonecutterBlock, player: Player, pos: BlockPos): bool {.impl: "stonecutterblock_use".} =
  if not player.abilities.getBool(Abilities.INSTABUILD):
    player.startStonecutting(pos)
  true

proc isCraftingBlock(self: StonecutterBlock): bool {.impl: "stonecutterblock_isCraftingBlock".} =
  true

proc destruct(self: StonecutterBlock) {.impl: "stonecutterblock_destruct".} =
  Block_destruct(self)
