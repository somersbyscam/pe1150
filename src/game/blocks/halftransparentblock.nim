import api

proc construct(self: HalfTransparentBlock, name: string, id: int32, material: Material, a3: bool) {.impl: "halftransparentblock_construct".} =
  construct(Block(self), name, id, material)
  self.unk27c = a3
  self.setSolid(false)
  self.renderLayer = BlockRenderLayer(1)

proc destruct(self: HalfTransparentBlock) {.impl: "halftransparentblock_destruct".} =
  Block_destruct(self)
