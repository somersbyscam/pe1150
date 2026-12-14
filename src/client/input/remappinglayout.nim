import api

proc construct(self: RemappingLayout) {.impl: "remappinglayout_construct".} =
  self.keymappings = @[]
  self.defaultKeymappings = @[]

proc destruct(self: RemappingLayout) {.impl: "remappinglayout_destruct".} =
  self.keymappings = @[]
  self.defaultKeymappings = @[]

proc setMapping(self: RemappingLayout, action: string, key: int32) {.impl: "remappinglayout_setMapping".} =
  for m in self.keymappings.mitems:
    if m.getAction() == action:
      m.setKeys(@[key])
      return

proc setMapping(self: RemappingLayout, action: string, keys: seq[int32]) {.impl: "remappinglayout_setMappingV2".} =
  for m in self.keymappings.mitems:
    if m.getAction() == action:
      m.setKeys(keys)
      return

proc setMappingWithRawInput(self: RemappingLayout, action: string, key: int32, rawType: RawInputType) {.impl: "remappinglayout_setMappingWithRawInput".} =
  self.setMapping(action, key)

proc getKeymappingByIndex(self: RemappingLayout, index: uint32): ptr Keymapping {.impl: "remappinglayout_getKeymappingByIndex".} =
  if index >= uint32(self.keymappings.len):
    return nil
  addr self.keymappings[index]

proc getKeymappingByAction(self: RemappingLayout, action: string): Keymapping {.impl: "remappinglayout_getKeymappingByAction".} =
  for m in self.keymappings:
    if m.getAction() == action:
      return m
  construct(result, "", 0'i32)

proc getAdjustedKey(self: RemappingLayout, key: int32): int32 {.impl: "remappinglayout_getAdjustedKey".} =
  key

proc getMappedKeyName(self: RemappingLayout, key: int32): string {.impl: "remappinglayout_getMappedKeyName".} =
  $key

proc resetToDefaultMapping(self: RemappingLayout) {.impl: "remappinglayout_resetToDefaultMapping".} =
  self.keymappings = self.defaultKeymappings

proc unassignKeyAtIndex(self: RemappingLayout, index: uint32) {.impl: "remappinglayout_unassignKeyAtIndex".} =
  if index < uint32(self.keymappings.len):
    self.keymappings[index].unassign()

proc unassignKey(self: RemappingLayout, duplicate: DuplicateKey) {.impl: "remappinglayout_unassignKey".} =
  if duplicate.index >= 0 and duplicate.index < self.keymappings.len:
    self.keymappings[duplicate.index].unassign(duplicate.key)

proc defaultKeyAtIndex(self: RemappingLayout, index: uint32) {.impl: "remappinglayout_defaultKeyAtIndex".} =
  if index < uint32(self.keymappings.len) and index < uint32(self.defaultKeymappings.len):
    self.keymappings[index].assign(self.defaultKeymappings[index])

proc generateIndicesOfDuplicates(self: RemappingLayout): seq[DuplicateKey] {.impl: "remappinglayout_generateIndicesOfDuplicates".} =
  var seen: SortedSet[int32]
  var duplicated: SortedSet[int32]
  for m in self.keymappings:
    if m.isAssigned():
      for k in m.getKeys():
        if k notin seen:
          seen.incl k
        else:
          duplicated.incl k
  for i in 0 ..< self.keymappings.len:
    for k in self.keymappings[i].getKeys():
      if k in duplicated:
        result.add DuplicateKey(index: int32(i), key: k)

proc getNumKeymappings(self: RemappingLayout): int32 {.impl: "remappinglayout_getNumKeymappings".} =
  int32(self.keymappings.len)

proc getSaveString(self: RemappingLayout, action: string): string {.impl: "remappinglayout_getSaveString".} =
  ""
