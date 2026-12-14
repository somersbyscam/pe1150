import api

proc construct(self: BookshelfBlock, name: string, id: int32) {.impl: "bookshelfblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(2)))

proc getResourceCount(self: BookshelfBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "bookshelfblock_getResourceCount".} =
  3

proc getResource(self: BookshelfBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "bookshelfblock_getResource".} =
  int32(Item.mBook.id)

proc destruct(self: BookshelfBlock) {.impl: "bookshelfblock_destruct".} =
  Block_destruct(self)
