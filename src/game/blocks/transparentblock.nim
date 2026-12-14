import api

proc construct(self: TransparentBlock, name: string, id: int32, a2: Material, a3: bool) {.impl: "transparentblock_construct".} =
  construct(Block(self), name, id, a2)
  self.unk27c = a3
  self.setSolid(false)

proc shouldRenderFace(self: TransparentBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: AABB): bool {.impl: "transparentblock_shouldRenderFace".} =
  let other = a0.getBlockID(a1)
  if not self.unk27c and other.value == self.blockId.value:
    return false
  Block_shouldRenderFace(self, a0, a1, a2, a3)

proc destruct(self: TransparentBlock) {.impl: "transparentblock_destruct".} =
  Block_destruct(self)
