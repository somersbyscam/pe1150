import api

proc name(self: LeveldbInternalFilterPolicy): cstring {.impl: "leveldbinternalfilterpolicy_name".} =
  self.userPolicy.name()

proc createFilter(self: LeveldbInternalFilterPolicy, a0: ptr UncheckedArray[LeveldbSlice], a1: int32, a2: ptr string) {.impl: "leveldbinternalfilterpolicy_createFilter".} =
  for i in 0 ..< int(a1):
    a0[i] = ldbExtractUserKey(a0[i])
  self.userPolicy.createFilter(a0, a1, a2)

proc keyMayMatch(self: LeveldbInternalFilterPolicy, a0: LeveldbSlice, a1: LeveldbSlice): bool {.impl: "leveldbinternalfilterpolicy_keyMayMatch".} =
  self.userPolicy.keyMayMatch(ldbExtractUserKey(a0), a1)

proc destruct(self: LeveldbInternalFilterPolicy) {.impl: "leveldbinternalfilterpolicy_destruct".} =
  LeveldbFilterPolicy_destruct(self)
