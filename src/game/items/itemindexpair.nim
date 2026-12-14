import api

proc construct(self: var ItemIndexPair, inst: ItemInstance, index: int32) {.impl: "itemindexpair_construct".} =
  construct(self.inst, inst)
  self.index = index
