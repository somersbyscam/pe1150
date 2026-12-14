import api

proc call(self: var ListTagIntAdder, name: string, value: int32): ListTagIntAdder {.impl: "listtagintadder_call".} =
  if self.tag == nil:
    self.tag = newListTag()
  self.tag.add(newIntTag(name, value))
  self

proc call(self: var ListTagIntAdder, value: int32): ListTagIntAdder {.impl: "listtagintadder_callV2".} =
  self.call("", value)
