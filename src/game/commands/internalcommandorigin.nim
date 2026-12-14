import api
import game/commands/commandstypes

proc getRequestId(self: InternalCommandOrigin): string {.impl: "internalcommandorigin_getRequestId".} =
  emptyGuid

proc getName(self: InternalCommandOrigin): string {.impl: "internalcommandorigin_getName".} =
  ""

proc getBlockPosition(self: InternalCommandOrigin): BlockPos {.impl: "internalcommandorigin_getBlockPosition".} =
  BlockPos()

proc getWorldPosition(self: InternalCommandOrigin): Vec3 {.impl: "internalcommandorigin_getWorldPosition".} =
  Vec3()

proc getLevel(self: InternalCommandOrigin): Level {.impl: "internalcommandorigin_getLevel".} =
  nil

proc getEntity(self: InternalCommandOrigin): Entity {.impl: "internalcommandorigin_getEntity".} =
  nil

proc getRegion(self: InternalCommandOrigin): BlockSource {.impl: "internalcommandorigin_getRegion".} =
  nil

proc getPermissionsLevel(self: InternalCommandOrigin): CommandPermissionLevel {.impl: "internalcommandorigin_getPermissionsLevel".} =
  CommandPermissionLevel(5)

proc getOriginType(self: InternalCommandOrigin): CommandOriginType {.impl: "internalcommandorigin_getOriginType".} =
  cotInternal

proc toCommandOriginData(self: InternalCommandOrigin): CommandOriginData {.impl: "internalcommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()

proc clone(self: InternalCommandOrigin): CommandOrigin {.impl: "internalcommandorigin_clone".} =
  nil

proc destruct(self: InternalCommandOrigin) {.impl: "internalcommandorigin_destruct".} =
  discard
