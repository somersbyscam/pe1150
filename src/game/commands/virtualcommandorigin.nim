import api

proc construct(self: VirtualCommandOrigin, outputReceiver: CommandOrigin, origin: CommandOrigin, pos: BlockPos) {.impl: "virtualcommandorigin_construct".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.pos = pos
  self.origin = nil
  self.outputReceiver = outputReceiver.clone()
  if origin.getOriginType() == cotVirtual:
    self.origin = VirtualCommandOrigin(origin).origin.clone()
  else:
    self.origin = origin.clone()

proc getEncapsulatedOrigin(self: VirtualCommandOrigin): CommandOrigin {.impl: "virtualcommandorigin_getEncapsulatedOrigin".} =
  self.origin

proc construct(self: VirtualCommandOrigin, outputReceiver: CommandOrigin, entity: Entity, pos: BlockPos) {.impl: "virtualcommandorigin_constructV2".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.pos = pos
  self.origin = nil
  self.outputReceiver = outputReceiver.clone()
  if entity.getEntityTypeId() == 0x13f:
    self.origin = newPlayerCommandOrigin(Player(entity))
  else:
    self.origin = newEntityCommandOrigin(entity)

proc construct2(self: VirtualCommandOrigin, outputReceiver: CommandOrigin, origin: CommandOrigin, pos: BlockPos) {.impl: "virtualcommandorigin_construct2".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.pos = pos
  self.origin = origin
  self.outputReceiver = outputReceiver

proc getRequestId(self: VirtualCommandOrigin): string {.impl: "virtualcommandorigin_getRequestId".} =
  self.outputReceiver.getRequestId()

proc getName(self: VirtualCommandOrigin): string {.impl: "virtualcommandorigin_getName".} =
  self.origin.getName()

proc getBlockPosition(self: VirtualCommandOrigin): BlockPos {.impl: "virtualcommandorigin_getBlockPosition".} =
  self.pos

proc getWorldPosition(self: VirtualCommandOrigin): Vec3 {.impl: "virtualcommandorigin_getWorldPosition".} =
  initVec3(self.pos)

proc getLevel(self: VirtualCommandOrigin): Level {.impl: "virtualcommandorigin_getLevel".} =
  self.origin.getLevel()

proc getEntity(self: VirtualCommandOrigin): Entity {.impl: "virtualcommandorigin_getEntity".} =
  self.origin.getEntity()

proc getRegion(self: VirtualCommandOrigin): BlockSource {.impl: "virtualcommandorigin_getRegion".} =
  self.origin.getRegion()

proc getPermissionsLevel(self: VirtualCommandOrigin): CommandPermissionLevel {.impl: "virtualcommandorigin_getPermissionsLevel".} =
  self.outputReceiver.getPermissionsLevel()

proc getOriginType(self: VirtualCommandOrigin): CommandOriginType {.impl: "virtualcommandorigin_getOriginType".} =
  cotVirtual

proc toCommandOriginData(self: VirtualCommandOrigin): CommandOriginData {.impl: "virtualcommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = cotVirtual
  result.origin = new CommandOriginData
  result.origin[] = initCommandOriginData(self.origin.toCommandOriginData())
  result.outputReceiver = new CommandOriginData
  result.outputReceiver[] = initCommandOriginData(self.outputReceiver.toCommandOriginData())

proc getSourceId(self: VirtualCommandOrigin): NetworkIdentifier {.impl: "virtualcommandorigin_getSourceId".} =
  self.outputReceiver.getSourceId()

proc getOutputReceiver(self: VirtualCommandOrigin): CommandOrigin {.impl: "virtualcommandorigin_getOutputReceiver".} =
  self.outputReceiver

proc canRunCommand(self: VirtualCommandOrigin, command: Command): bool {.impl: "virtualcommandorigin_canRunCommand".} =
  uint8(command.commandType) == 3 and command.unk19

proc hasChatPerms(self: VirtualCommandOrigin): bool {.impl: "virtualcommandorigin_hasChatPerms".} =
  self.outputReceiver.hasChatPerms()

proc hasTellPerms(self: VirtualCommandOrigin): bool {.impl: "virtualcommandorigin_hasTellPerms".} =
  self.outputReceiver.hasTellPerms()

proc clone(self: VirtualCommandOrigin): CommandOrigin {.impl: "virtualcommandorigin_clone".} =
  newVirtualCommandOrigin(self.outputReceiver, self.origin, self.pos)

proc destruct(self: VirtualCommandOrigin) {.impl: "virtualcommandorigin_destruct".} =
  self.outputReceiver = nil
  self.origin = nil
