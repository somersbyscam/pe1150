import api

proc construct(self: var LegacyPackIdVersion, id: string, version: string) {.impl: "legacypackidversion_construct".} =
  self.id = id
  self.version = version

proc getUpgradedPackId(self: LegacyPackIdVersion): PackIdVersion {.impl: "legacypackidversion_getUpgradedPackId".} =
  var id = MceUUID.fromString(self.id)
  if id.hi == 0 and id.lo == 0:
    id = MceUUID.seedFromString(self.id)
  var version: SemVersion
  construct(version)
  discard SemVersion.fromString(self.version, version)

  if not version.validVersion and not version.unk16:
    construct(version, 1'u16, 0'u16, 0'u16, "", "", false)
  initPackIdVersion(id, version)
