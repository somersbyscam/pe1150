import api

proc construct(self: BedrockBlock, name: string, id: int32) {.impl: "bedrockblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))

proc getResource(self: BedrockBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "bedrockblock_getResource".} =
  int32(Block.mBedrock.blockId.value)

proc asItemInstance(self: BedrockBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "bedrockblock_asItemInstance".} =
  initItemInstance(Block.mBedrock)

proc getSilkTouchItemInstance(self: BedrockBlock, aux: uint8): ItemInstance {.impl: "bedrockblock_getSilkTouchItemInstance".} =
  initItemInstance(Block.mBedrock)

proc isInfiniburnBlock(self: BedrockBlock, aux: int32): bool {.impl: "bedrockblock_isInfiniburnBlock".} =
  aux == 1 or Block_isInfiniburnBlock(self, aux)

proc destruct(self: BedrockBlock) {.impl: "bedrockblock_destruct".} =
  Block_destruct(self)
