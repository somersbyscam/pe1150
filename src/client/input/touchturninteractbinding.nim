import api

proc construct(self: var TouchTurnInteractBinding, a0: string, a1: string, a2: string, a3: string) {.impl: "touchturninteractbinding_construct".} =
  self.unk0 = a0
  self.unk4 = a1
  self.unk8 = a2
  self.unkc = a3

proc destruct(self: var TouchTurnInteractBinding) {.impl: "touchturninteractbinding_destruct".} =
  discard

proc construct(self: var TouchTurnInteractBinding, other: TouchTurnInteractBinding) {.impl: "touchturninteractbinding_constructV2".} =
  self = other
