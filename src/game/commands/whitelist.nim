import api

proc destruct(self: var Whitelist) {.impl: "whitelist_destruct".} =
  discard

proc isAllowed(self: Whitelist, uuid: MceUUID, name: string): bool {.impl: "whitelist_isAllowed".} =
  if uuid != MceUUID():
    for entry in self.entries:
      if entry.uuid == uuid:
        result = true
        break
  for entry in self.entries:
    if entry.unk14 == name:
      return true

proc isIgnoringPlayerLimit(self: Whitelist, uuid: MceUUID, name: string): bool {.impl: "whitelist_isIgnoringPlayerLimit".} =
  for entry in self.entries:
    var matched = true
    if uuid == MceUUID() or uuid != entry.uuid:
      matched = name != "" and entry.unk14 == name
    if matched and entry.ignoresPlayerLimit:
      return true
  false

proc clear(self: var Whitelist) {.impl: "whitelist_clear".} =
  self.entries.setLen(0)
