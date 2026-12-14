import api

proc construct(self: DedicatedServerCommandOrigin, requestId: string, minecraft: Minecraft) {.impl: "dedicatedservercommandorigin_construct".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.minecraft = minecraft
  self.requestId = requestId

proc getRequestId(self: DedicatedServerCommandOrigin): string {.impl: "dedicatedservercommandorigin_getRequestId".} =
  self.requestId

proc getName(self: DedicatedServerCommandOrigin): string {.impl: "dedicatedservercommandorigin_getName".} =
  I18n.get("commands.origin.server")

proc getBlockPosition(self: DedicatedServerCommandOrigin): BlockPos {.impl: "dedicatedservercommandorigin_getBlockPosition".} =
  BlockPos()

proc getWorldPosition(self: DedicatedServerCommandOrigin): Vec3 {.impl: "dedicatedservercommandorigin_getWorldPosition".} =
  Vec3()

proc getLevel(self: DedicatedServerCommandOrigin): Level {.impl: "dedicatedservercommandorigin_getLevel".} =
  self.minecraft.getLevel()

proc getEntity(self: DedicatedServerCommandOrigin): Entity {.impl: "dedicatedservercommandorigin_getEntity".} =
  nil

proc getRegion(self: DedicatedServerCommandOrigin): BlockSource {.impl: "dedicatedservercommandorigin_getRegion".} =
  let level = self.minecraft.getLevel()
  if level != nil:
    let dimension = level.getDimension(DimensionId(0))
    if dimension != nil:
      result = dimension.getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD()

proc getPermissionsLevel(self: DedicatedServerCommandOrigin): CommandPermissionLevel {.impl: "dedicatedservercommandorigin_getPermissionsLevel".} =
  CommandPermissionLevel(4)

proc getOriginType(self: DedicatedServerCommandOrigin): CommandOriginType {.impl: "dedicatedservercommandorigin_getOriginType".} =
  cotDedicatedServer

proc toCommandOriginData(self: DedicatedServerCommandOrigin): CommandOriginData {.impl: "dedicatedservercommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()

proc clone(self: DedicatedServerCommandOrigin): CommandOrigin {.impl: "dedicatedservercommandorigin_clone".} =
  let res = newDedicatedServerCommandOrigin(self.requestId, self.minecraft)
  res.setSourceId(self.sourceId)
  res

proc canCallHiddenCommands(self: DedicatedServerCommandOrigin): bool {.impl: "dedicatedservercommandorigin_canCallHiddenCommands".} =
  true

proc canRunCommand(self: DedicatedServerCommandOrigin, command: Command): bool {.impl: "dedicatedservercommandorigin_canRunCommand".} =
  uint8(command.commandType) - 3 < 2

proc destruct(self: DedicatedServerCommandOrigin) {.impl: "dedicatedservercommandorigin_destruct".} =
  discard
