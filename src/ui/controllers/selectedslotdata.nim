import api

proc clear(self: var SelectedSlotData) {.impl: "selectedslotdata_clear".} =
  self.collectionName.setLen(0)
  self.index = -1
  self.unk8 = false
