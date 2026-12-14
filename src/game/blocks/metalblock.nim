import api

proc construct(self: MetalBlock, name: string, id: int32) {.impl: "metalblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(4)))

proc destruct(self: MetalBlock) {.impl: "metalblock_destruct".} =
  Block_destruct(self)
