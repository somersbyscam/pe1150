import api

proc construct(self: var TouchTextButtonBinding, other: TouchTextButtonBinding) {.impl: "touchtextbuttonbinding_construct".} =
  self = other

proc destruct(self: var TouchTextButtonBinding) {.impl: "touchtextbuttonbinding_destruct".} =
  discard

proc construct(self: var TouchTextButtonBinding, a0: string, a1: string, a2: string, a3: string, colors: ButtonColors, a5: int32, a6: int32, a7: int32, a8: int32, a9: bool, a10: int32) {.impl: "touchtextbuttonbinding_constructV2".} =
  self.unk0 = a0
  self.unk4 = a1
  self.unk8 = a2
  self.unkc = a3
  self.colors = colors
  self.unk30 = a5
  self.unk34 = a6
  self.unk38 = a7
  self.unk3c = a8
  self.unk40 = a9
  self.unk44 = a10
