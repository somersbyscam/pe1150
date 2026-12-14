import api

proc construct(self: var AutoPlaceItem, name: string, flag: bool) {.impl: "autoplaceitem_construct".} =
  self.name = name
  self.unk4 = flag
