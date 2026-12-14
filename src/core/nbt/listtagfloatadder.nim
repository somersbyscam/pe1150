import api

proc call(self: var ListTagFloatAdder, name: string, value: float32): ListTagFloatAdder {.impl: "listtagfloatadder_call".} =
  if self.tag == nil:
    self.tag = newListTag()
  self.tag.add(newFloatTag(name, value))
  self

proc call(self: var ListTagFloatAdder, value: float32): ListTagFloatAdder {.impl: "listtagfloatadder_callV2".} =
  self.call("", value)
