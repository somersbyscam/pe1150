import api

proc construct(self: var WorldInfo, worldType: WorldInfoType) {.impl: "worldinfo_construct".} =
  self.worldType = worldType

proc getWorldType(self: WorldInfo): WorldInfoType {.impl: "worldinfo_getWorldType".} =
  self.worldType

proc setWorldType(self: var WorldInfo, worldType: WorldInfoType) {.impl: "worldinfo_setWorldType".} =
  self.worldType = worldType

proc getStatus(self: WorldInfo): WorldInfoStatus {.impl: "worldinfo_getStatus".} =
  self.status

proc setStatus(self: var WorldInfo, status: WorldInfoStatus) {.impl: "worldinfo_setStatus".} =
  self.status = status
