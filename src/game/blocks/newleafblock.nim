import api

proc construct(self: NewLeafBlock, name: string, id: int32) {.impl: "newleafblock_construct".} =
  construct(LeafBlock(self), name, id)

proc getVariant(self: NewLeafBlock, a0: int32): int32 {.impl: "newleafblock_getVariant".} =
  let t = cast[uint32](self.getLeafType(a0))
  var v = if t < 2: t else: 0'u32
  if not self.unk27d:
    v += 2
  cast[int32](v)

proc dropExtraLoot(self: NewLeafBlock, a0: BlockSource, a1: BlockPos, a2: int32) {.impl: "newleafblock_dropExtraLoot".} =
  if self.getLeafType(a2) == 1:
    discard self.popResource(a0, a1, initItemInstance(Item.mApple, 1, 0))

proc buildDescriptionName(self: NewLeafBlock, aux: uint8): string {.impl: "newleafblock_buildDescriptionName".} =
  const names = ["acacia", "big_oak"]
  let t = cast[uint32](self.getLeafType(int32(aux)))
  var s = self.descriptionId
  s.add "."
  s.add names[if t < 2: t else: 0'u32]
  s.add ".name"
  I18n.get(s)

proc getSpawnResourcesAuxValue(self: NewLeafBlock, aux: uint8): uint8 {.impl: "newleafblock_getSpawnResourcesAuxValue".} =
  LeafBlock_getSpawnResourcesAuxValue(self, aux) + 4

proc destruct(self: NewLeafBlock) {.impl: "newleafblock_destruct".} =
  LeafBlock_destruct(self)
