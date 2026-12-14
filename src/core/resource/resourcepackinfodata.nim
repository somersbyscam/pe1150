import api

proc destruct(self: var ResourcePackInfoData) {.impl: "resourcepackinfodata_destruct".} =
  discard

proc construct(self: var ResourcePackInfoData, id: MceUUID, version: SemVersion, size: uint64, contentKey: string) {.impl: "resourcepackinfodata_construct".} =
  construct(self.identity, id, version)
  self.size = size
  self.contentKey = contentKey
