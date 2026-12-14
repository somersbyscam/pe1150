import api
import game/commands/commandstypes

proc construct(self: DevConsoleCommandOrigin) {.impl: "devconsolecommandorigin_construct".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.playerId = EntityUniqueID(id: -1)
  self.level = nil

proc construct(self: DevConsoleCommandOrigin, playerId: EntityUniqueID, level: Level) {.impl: "devconsolecommandorigin_constructV2".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.playerId = playerId
  self.level = level

proc getRequestId(self: DevConsoleCommandOrigin): string {.impl: "devconsolecommandorigin_getRequestId".} =
  emptyGuid

proc getName(self: DevConsoleCommandOrigin): string {.impl: "devconsolecommandorigin_getName".} =
  I18n.get("commands.origin.devconsole")

proc getBlockPosition(self: DevConsoleCommandOrigin): BlockPos {.impl: "devconsolecommandorigin_getBlockPosition".} =
  initBlockPos(self.getWorldPosition())

proc getWorldPosition(self: DevConsoleCommandOrigin): Vec3 {.impl: "devconsolecommandorigin_getWorldPosition".} =
  if self.level != nil:
    let player = self.level.getPlayer(self.playerId)
    if player != nil:
      return MinecraftObjectLayer().getFeetPos(player)
  Vec3()

proc getLevel(self: DevConsoleCommandOrigin): Level {.impl: "devconsolecommandorigin_getLevel".} =
  self.level

proc getEntity(self: DevConsoleCommandOrigin): Entity {.impl: "devconsolecommandorigin_getEntity".} =
  if self.level != nil:
    result = self.level.getPlayer(self.playerId)

proc getRegion(self: DevConsoleCommandOrigin): BlockSource {.impl: "devconsolecommandorigin_getRegion".} =
  if self.level != nil:
    let player = self.level.getPlayer(self.playerId)
    if player != nil:
      result = player.getRegion()

proc getPermissionsLevel(self: DevConsoleCommandOrigin): CommandPermissionLevel {.impl: "devconsolecommandorigin_getPermissionsLevel".} =
  CommandPermissionLevel(3)

proc clone(self: DevConsoleCommandOrigin): CommandOrigin {.impl: "devconsolecommandorigin_clone".} =
  let res = newDevConsoleCommandOrigin(self.playerId, self.level)
  res.sourceId = self.sourceId
  res

proc canRunCommand(self: DevConsoleCommandOrigin, command: Command): bool {.impl: "devconsolecommandorigin_canRunCommand".} =
  true

proc canCallHiddenCommands(self: DevConsoleCommandOrigin): bool {.impl: "devconsolecommandorigin_canCallHiddenCommands".} =
  true

proc getOriginType(self: DevConsoleCommandOrigin): CommandOriginType {.impl: "devconsolecommandorigin_getOriginType".} =
  cotDevConsole

proc toCommandOriginData(self: DevConsoleCommandOrigin): CommandOriginData {.impl: "devconsolecommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()
  result.entityId = self.playerId

proc destruct(self: DevConsoleCommandOrigin) {.impl: "devconsolecommandorigin_destruct".} =
  discard
