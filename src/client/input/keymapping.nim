import api

proc construct(self: var Keymapping, action: string, key: int32) {.impl: "keymapping_construct".} =
  self.action = action
  self.keys = @[key]

proc construct(self: var Keymapping, action: string, keys: seq[int32]) {.impl: "keymapping_constructV2".} =
  self.action = action
  self.keys = keys

proc getAction(self: Keymapping): string {.impl: "keymapping_getAction".} =
  self.action

proc getLocalizedAction(self: Keymapping): string {.impl: "keymapping_getLocalizedAction".} =
  I18n.get(self.action)

proc getKeyCount(self: Keymapping): int32 {.impl: "keymapping_getKeyCount".} =
  int32(self.keys.len)

proc getKeys(self: Keymapping): seq[int32] {.impl: "keymapping_getKeys".} =
  self.keys

proc setKeys(self: var Keymapping, keys: seq[int32]) {.impl: "keymapping_setKeys".} =
  self.keys = keys

proc addKey(self: var Keymapping, key: int32) {.impl: "keymapping_addKey".} =
  self.keys.add key

proc unassign(self: var Keymapping) {.impl: "keymapping_unassign".} =
  self.keys.setLen(0)
  self.keys.add 0'i32

proc unassign(self: var Keymapping, key: int32) {.impl: "keymapping_unassignV2".} =
  if self.keys.len == 0:
    return
  var at = self.keys.len
  for i in 0 ..< self.keys.len:
    if self.keys[i] == key:
      at = i
      break

  if at < self.keys.len:
    swap(self.keys[at], self.keys[^1])
  self.keys.setLen(self.keys.len - 1)
  if self.keys.len == 0:
    self.keys.add 0'i32

proc isAssigned(self: Keymapping): bool {.impl: "keymapping_isAssigned".} =
  self.keys.len > 0 and self.keys[0] != 0

proc isAltKey(self: Keymapping): bool {.impl: "keymapping_isAltKey".} =
  if self.keys.len == 0 or self.keys[0] == 0:
    return false
  for k in self.keys:
    if k < 0:
      return true
  false

proc assign(self: var Keymapping, other: Keymapping) {.impl: "keymapping_assign".} =
  self.action = other.action
  self.keys = other.keys
