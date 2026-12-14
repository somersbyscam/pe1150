import api

proc construct(self: DirtBlock, name: string, id: int32) {.impl: "dirtblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(1)))

proc destruct(self: DirtBlock) {.impl: "dirtblock_destruct".} =
  Block_destruct(self)
