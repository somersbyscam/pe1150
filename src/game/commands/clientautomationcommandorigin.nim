import api

proc construct(self: ClientAutomationCommandOrigin, requestId: string) {.impl: "clientautomationcommandorigin_construct".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.requestId = requestId

proc getRequestId(self: ClientAutomationCommandOrigin): string {.impl: "clientautomationcommandorigin_getRequestId".} =
  self.requestId

proc getName(self: ClientAutomationCommandOrigin): string {.impl: "clientautomationcommandorigin_getName".} =
  I18n.get("commands.origin.external")

proc getBlockPosition(self: ClientAutomationCommandOrigin): BlockPos {.impl: "clientautomationcommandorigin_getBlockPosition".} =
  BlockPos()

proc getWorldPosition(self: ClientAutomationCommandOrigin): Vec3 {.impl: "clientautomationcommandorigin_getWorldPosition".} =
  Vec3()

proc getLevel(self: ClientAutomationCommandOrigin): Level {.impl: "clientautomationcommandorigin_getLevel".} =
  nil

proc getEntity(self: ClientAutomationCommandOrigin): Entity {.impl: "clientautomationcommandorigin_getEntity".} =
  nil

proc getRegion(self: ClientAutomationCommandOrigin): BlockSource {.impl: "clientautomationcommandorigin_getRegion".} =
  nil

proc getPermissionsLevel(self: ClientAutomationCommandOrigin): CommandPermissionLevel {.impl: "clientautomationcommandorigin_getPermissionsLevel".} =
  CommandPermissionLevel(3)

proc getOriginType(self: ClientAutomationCommandOrigin): CommandOriginType {.impl: "clientautomationcommandorigin_getOriginType".} =
  cotClientAutomation

proc toCommandOriginData(self: ClientAutomationCommandOrigin): CommandOriginData {.impl: "clientautomationcommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()
  result.requestId = self.requestId

proc clone(self: ClientAutomationCommandOrigin): CommandOrigin {.impl: "clientautomationcommandorigin_clone".} =
  let res = newClientAutomationCommandOrigin(self.requestId)
  res.setSourceId(self.sourceId)
  res

proc canCallHiddenCommands(self: ClientAutomationCommandOrigin): bool {.impl: "clientautomationcommandorigin_canCallHiddenCommands".} =
  true

proc canRunCommand(self: ClientAutomationCommandOrigin, command: Command): bool {.impl: "clientautomationcommandorigin_canRunCommand".} =
  uint8(command.commandType) - 1 < 2

proc destruct(self: ClientAutomationCommandOrigin) {.impl: "clientautomationcommandorigin_destruct".} =
  discard
