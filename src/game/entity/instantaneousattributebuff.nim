import api

proc destruct(self: InstantaneousAttributeBuff) {.impl: "InstantaneousAttributeBuff_destruct".} =
  self.valueAmplifier = nil
  self.durationAmplifier = nil

proc construct(self: InstantaneousAttributeBuff, amount: float32, kind: AttributeBuffType) {.impl: "instantaneousattributebuff_construct".} =
  construct(AttributeBuff(self), amount, 2, kind)

proc isInstantaneous(self: InstantaneousAttributeBuff): bool {.impl: "instantaneousattributebuff_isInstantaneous".} =
  true

proc isSerializable(self: InstantaneousAttributeBuff): bool {.impl: "instantaneousattributebuff_isSerializable".} =
  false
