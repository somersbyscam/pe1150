import api

proc construct(self: var EffectDisplayInfo) {.impl: "effectdisplayinfo_construct".} =
  self.unk0 = 0
  construct(self.area)
  construct(self.iconArea)
