import api

proc construct(self: var TouchGlyphButtonBinding, other: TouchGlyphButtonBinding) {.impl: "touchglyphbuttonbinding_construct".} =
  self = other

proc construct(self: var TouchGlyphButtonBinding, a0: string, a1: string, a2: string, colors: ButtonColors, a4: int32, a5: int32, a6: int32, a7: int32, a8: bool, a9: int32, a10: float32, a11: bool) {.impl: "touchglyphbuttonbinding_constructV2".} =
  self.unk0 = a0
  self.unk4 = a1
  self.unk8 = a2
  self.colors = colors
  self.unk2c = a4
  self.unk30 = a5
  self.unk34 = a6
  self.unk38 = a7
  self.unk3c = a8
  self.unk40 = a9
  self.unk44 = a10
  self.unk48 = a11
