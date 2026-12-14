import api

proc construct(self: var PackIdVersion) {.impl: "packidversion_construct".} =
  self.id = MceUUID()
  construct(self.version)

proc construct(self: var PackIdVersion, id: string, version: string) {.impl: "packidversion_constructV2".} =
  self.id = MceUUID()
  construct(self.version)
  self.id = MceUUID.fromString(id)
  discard SemVersion.fromString(version, self.version)

proc construct(self: var PackIdVersion, id: MceUUID, version: SemVersion) {.impl: "packidversion_constructV3".} =
  self.id = id
  self.version = version

proc `==`(self: PackIdVersion, other: PackIdVersion): bool {.impl: "packidversion_operator".} =
  if self.id.hi == other.id.hi and self.id.lo == other.id.lo:
    self.version == other.version
  else:
    false

proc `<`(self: PackIdVersion, other: PackIdVersion): bool {.impl: "packidversion_operatorV2".} =
  if self.id.hi < other.id.hi:
    return true
  if self.id.hi > other.id.hi:
    return false
  if self.id.lo < other.id.lo:
    return true
  if self.id.lo > other.id.lo:
    return false
  self.version < other.version

proc satisfies(self: PackIdVersion, other: PackIdVersion): bool {.impl: "packidversion_satisfies".} =
  if self.id.hi == other.id.hi and self.id.lo == other.id.lo:
    self.version.satisfies(other.version)
  else:
    false
