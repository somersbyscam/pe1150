import api
import game/commands/commandstypes

proc construct(self: GameArgumentCommandOrigin) {.impl: "gameargumentcommandorigin_construct".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.unk94 = ""

proc getRequestId(self: GameArgumentCommandOrigin): string {.impl: "gameargumentcommandorigin_getRequestId".} =
  emptyGuid

proc getName(self: GameArgumentCommandOrigin): string {.impl: "gameargumentcommandorigin_getName".} =
  I18n.get("commands.origin.external")

proc getBlockPosition(self: GameArgumentCommandOrigin): BlockPos {.impl: "gameargumentcommandorigin_getBlockPosition".} =
  BlockPos()

proc getWorldPosition(self: GameArgumentCommandOrigin): Vec3 {.impl: "gameargumentcommandorigin_getWorldPosition".} =
  Vec3()

proc getLevel(self: GameArgumentCommandOrigin): Level {.impl: "gameargumentcommandorigin_getLevel".} =
  nil

proc getEntity(self: GameArgumentCommandOrigin): Entity {.impl: "gameargumentcommandorigin_getEntity".} =
  nil

proc getRegion(self: GameArgumentCommandOrigin): BlockSource {.impl: "gameargumentcommandorigin_getRegion".} =
  nil

proc getPermissionsLevel(self: GameArgumentCommandOrigin): CommandPermissionLevel {.impl: "gameargumentcommandorigin_getPermissionsLevel".} =
  CommandPermissionLevel(3)

proc getOriginType(self: GameArgumentCommandOrigin): CommandOriginType {.impl: "gameargumentcommandorigin_getOriginType".} =
  cotGameArgument

proc toCommandOriginData(self: GameArgumentCommandOrigin): CommandOriginData {.impl: "gameargumentcommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()

proc clone(self: GameArgumentCommandOrigin): CommandOrigin {.impl: "gameargumentcommandorigin_clone".} =
  let res = newGameArgumentCommandOrigin()
  res.sourceId = self.sourceId
  res

proc canCallHiddenCommands(self: GameArgumentCommandOrigin): bool {.impl: "gameargumentcommandorigin_canCallHiddenCommands".} =
  true

proc destruct(self: GameArgumentCommandOrigin) {.impl: "gameargumentcommandorigin_destruct".} =
  discard
