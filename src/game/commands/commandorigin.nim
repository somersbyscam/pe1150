import api
import game/commands/commandstypes

proc setSourceId(self: CommandOrigin, id: NetworkIdentifier) {.impl: "commandorigin_setSourceId".} =
  self.sourceId = id

proc getSourceId(self: CommandOrigin): NetworkIdentifier {.impl: "commandorigin_getSourceId".} =
  self.sourceId

proc getOutputReceiver(self: CommandOrigin): CommandOrigin {.impl: "commandorigin_getOutputReceiver".} =
  self

proc canCallHiddenCommands(self: CommandOrigin): bool {.impl: "commandorigin_canCallHiddenCommands".} =
  false

proc canRunCommand(self: CommandOrigin, command: Command): bool {.impl: "commandorigin_canRunCommand".} =
  uint8(command.commandType) == 3

proc hasChatPerms(self: CommandOrigin): bool {.impl: "commandorigin_hasChatPerms".} =
  let entity = self.getEntity()
  if entity == nil or not entity.hasType(EntityType(0x13f)):
    return true
  Player(entity).isChatAllowed()

proc hasTellPerms(self: CommandOrigin): bool {.impl: "commandorigin_hasTellPerms".} =
  let entity = self.getEntity()
  if entity == nil or not entity.hasType(EntityType(0x13f)):
    return true
  let player = Player(entity)
  if not player.abilities.getBool(abilityMuted):
    if not entity.getLevel().getGameRules().getBool(ruleGlobalMute):
      return true
  player.isTeacher()

proc fromCommandOriginData(T: typedesc[CommandOrigin], data: CommandOriginData, level: Level): CommandOrigin {.impl: "commandorigin_fromCommandOriginData".} =
  case data.kind
  of cotPlayer:
    let player = level.getPlayer(data.entityId)
    if player != nil:
      result = newPlayerCommandOrigin(player)
  of cotDevConsole:
    let player = level.getPlayer(data.entityId)
    if player != nil:
      result = newDevConsoleCommandOrigin(player.getUniqueID(), player.getLevel())
  of cotAutomationPlayer:
    let player = level.getPlayer(data.entityId)
    if player != nil:
      result = newAutomationPlayerCommandOrigin(data.requestId, player)
  of cotEntity:
    let entity = level.fetchEntity(data.entityId, false)
    if entity != nil:
      result = newEntityCommandOrigin(entity)
  of cotVirtual:
    let pos = BlockPos(x: cast[int32](data.entityId.id and 0xffffffff), y: cast[int32]((data.entityId.id shr 32) and 0xffffffff), z: data.unk18)
    let outputReceiver = CommandOrigin.fromCommandOriginData(data.outputReceiver[], level)
    let origin = CommandOrigin.fromCommandOriginData(data.origin[], level)
    let res = VirtualCommandOrigin()
    res.construct2(outputReceiver, origin, pos)
    result = res
  of cotInternal:
    result = InternalCommandOrigin(sourceId: NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3))
  else:
    discard

proc destruct(self: CommandOrigin) {.impl: "commandorigin_destruct".} =
  discard
