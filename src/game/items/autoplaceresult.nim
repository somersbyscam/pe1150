import api

proc construct(self: var AutoPlaceResult, name: string, value: int32) {.impl: "autoplaceresult_construct".} =
  self.name = name
  self.unk4 = value
