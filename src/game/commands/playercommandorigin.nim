import api
import game/commands/commandstypes

proc construct(self: PlayerCommandOrigin, player: Player) {.impl: "playercommandorigin_construct".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.playerId = player.getUniqueID()
  self.level = player.getLevel()

proc getRequestId(self: PlayerCommandOrigin): string {.impl: "playercommandorigin_getRequestId".} =
  emptyGuid

proc getName(self: PlayerCommandOrigin): string {.impl: "playercommandorigin_getName".} =
  let player = self.level.getPlayer(self.playerId)
  if player != nil:
    result = player.getNameTag()

proc getBlockPosition(self: PlayerCommandOrigin): BlockPos {.impl: "playercommandorigin_getBlockPosition".} =
  initBlockPos(self.getWorldPosition())

proc getWorldPosition(self: PlayerCommandOrigin): Vec3 {.impl: "playercommandorigin_getWorldPosition".} =
  let player = self.level.getPlayer(self.playerId)
  if player == nil:
    return Vec3()
  MinecraftObjectLayer().getFeetPos(player)

proc getLevel(self: PlayerCommandOrigin): Level {.impl: "playercommandorigin_getLevel".} =
  self.level

proc getEntity(self: PlayerCommandOrigin): Entity {.impl: "playercommandorigin_getEntity".} =
  self.level.getPlayer(self.playerId)

proc getRegion(self: PlayerCommandOrigin): BlockSource {.impl: "playercommandorigin_getRegion".} =
  let player = self.level.getPlayer(self.playerId)
  if player != nil:
    result = player.getRegion()

proc getPermissionsLevel(self: PlayerCommandOrigin): CommandPermissionLevel {.impl: "playercommandorigin_getPermissionsLevel".} =
  let player = self.level.getPlayer(self.playerId)
  if player == nil or not self.level.hasCommandsEnabled():
    return CommandPermissionLevel(0)
  player.getPermissions()

proc getOriginType(self: PlayerCommandOrigin): CommandOriginType {.impl: "playercommandorigin_getOriginType".} =
  cotPlayer

proc toCommandOriginData(self: PlayerCommandOrigin): CommandOriginData {.impl: "playercommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()
  result.entityId = self.playerId

proc canRunCommand(self: PlayerCommandOrigin, command: Command): bool {.impl: "playercommandorigin_canRunCommand".} =
  (uint8(command.commandType) and 0xfe) == 2

proc clone(self: PlayerCommandOrigin): CommandOrigin {.impl: "playercommandorigin_clone".} =
  let player = self.level.getPlayer(self.playerId)
  if player != nil:
    let res = newPlayerCommandOrigin(player)
    res.setSourceId(self.sourceId)
    result = res

proc destruct(self: PlayerCommandOrigin) {.impl: "playercommandorigin_destruct".} =
  discard
