import api

proc construct(self: AutomationPlayerCommandOrigin, requestId: string, player: Player) {.impl: "automationplayercommandorigin_construct".} =
  construct(PlayerCommandOrigin(self), player)
  self.requestId = requestId
  self.permissionsLevel = player.getPermissions()

proc getRequestId(self: AutomationPlayerCommandOrigin): string {.impl: "automationplayercommandorigin_getRequestId".} =
  self.requestId

proc getPermissionsLevel(self: AutomationPlayerCommandOrigin): CommandPermissionLevel {.impl: "automationplayercommandorigin_getPermissionsLevel".} =
  self.permissionsLevel

proc getOriginType(self: AutomationPlayerCommandOrigin): CommandOriginType {.impl: "automationplayercommandorigin_getOriginType".} =
  cotAutomationPlayer

proc getName(self: AutomationPlayerCommandOrigin): string {.impl: "automationplayercommandorigin_getName".} =
  I18n.get("commands.origin.external")

proc toCommandOriginData(self: AutomationPlayerCommandOrigin): CommandOriginData {.impl: "automationplayercommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()
  result.requestId = self.requestId
  result.entityId = self.playerId

proc clone(self: AutomationPlayerCommandOrigin): CommandOrigin {.impl: "automationplayercommandorigin_clone".} =
  let player = self.level.getPlayer(self.playerId)
  if player != nil:
    let res = newAutomationPlayerCommandOrigin(self.requestId, player)
    res.setSourceId(self.sourceId)
    result = res

proc canCallHiddenCommands(self: AutomationPlayerCommandOrigin): bool {.impl: "automationplayercommandorigin_canCallHiddenCommands".} =
  true

proc canRunCommand(self: AutomationPlayerCommandOrigin, command: Command): bool {.impl: "automationplayercommandorigin_canRunCommand".} =
  (uint8(command.commandType) and 0xfe) == 2

proc hasChatPerms(self: AutomationPlayerCommandOrigin): bool {.impl: "automationplayercommandorigin_hasChatPerms".} =
  true

proc hasTellPerms(self: AutomationPlayerCommandOrigin): bool {.impl: "automationplayercommandorigin_hasTellPerms".} =
  true

proc destruct(self: AutomationPlayerCommandOrigin) {.impl: "automationplayercommandorigin_destruct".} =
  discard
