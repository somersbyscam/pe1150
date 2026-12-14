import api

proc destruct(self: var OpsList) {.impl: "opslist_destruct".} =
  discard

proc construct(self: var OpsList, a0: bool) {.impl: "opslist_construct".} =
  self.unk0 = a0
  self.ops = @[]

proc isOp(self: OpsList, name: string): bool {.impl: "opslist_isOp".} =
  if name.len == 0:
    return false
  for op in self.ops:
    if op == name:
      return true
  false

proc clear(self: var OpsList) {.impl: "opslist_clear".} =
  self.ops.setLen(0)
