import gamemath
import api
import game/commands/commandstypes
import game/components/componentstypes

proc agentFail(output: CommandPropertyBag, key: string): MCRESULT =
  CommandUtils.errorMessage(output, key, @[])
  mcExecutionFail

proc checkAgent(agent: Agent, origin: CommandOrigin, output: CommandPropertyBag): bool =
  let entity = origin.getEntity()
  if agent != nil and entity != nil:
    let at = origin.getWorldPosition()
    let pos = agent.getPos()
    let x = pos.x - at.x
    let y = pos.y - at.y
    let z = pos.z - at.z
    if not (z * z + x * x + y * y >= 4096.0'f32):
      if int32(entity.getDimensionId()) == int32(agent.getDimensionId()):
        return true
  CommandUtils.errorMessage(output, "commands.agent.outofrange", @[])
  if entity != nil:
    Player(entity).displayLocalizableMessage("commands.agent.outofrange", @[], false)
  false

proc parseDirection(name: string): uint8 =
  case name
  of "up": 0'u8
  of "down": 1'u8
  of "forward": 2'u8
  of "back": 3'u8
  of "left": 4'u8
  of "right": 5'u8
  else: 6'u8

proc stringMember(root: JsonValue, key: string): string =
  if not root.isNull() and root.isObject():
    if root[key].isString():
      return root[key].asString("")
  Util.EMPTY_STRING

proc intMember(root: JsonValue, key: string): int32 =
  if not root.isNull() and root.isObject():
    if root[key].isInt() or root[key].isUInt():
      return root[key].asInt(0)
  0

template withAgent(origin: CommandOrigin, output: CommandPropertyBag, failKey: string, player, agent: untyped) =
  let entity = origin.getEntity()
  if entity == nil:
    return agentFail(output, failKey)
  let player = Player(entity)
  let agent = player.getAgent()
  if not checkAgent(agent, origin, output):
    return mcExecutionFail
  if agent == nil or agent.getAgentCommandComponent() == nil:
    return agentFail(output, failKey)

proc queueCommand(component: AgentCommandComponent, command: AgentCommandsCommand, output: CommandPropertyBag, failKey: string): MCRESULT =
  if component.addCommand(command):
    return mcSuccess
  agentFail(output, failKey)

template directionLambda(name: untyped, kind: typedesc, failKey: string) =
  proc name(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
    withAgent(origin, output, failKey, player, agent)
    let direction = parseDirection(stringMember(input.bag.json, "direction"))
    if direction == 6:
      return agentFail(output, failKey)
    let command = kind()
    construct(command, player, agent.getAgentCommandComponent(), AgentCommandsDirection(direction))
    queueCommand(agent.getAgentCommandComponent(), command, output, failKey)

proc createagentDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = origin.getEntity()
  if entity == nil:
    return agentFail(output, "commands.agent.createagent.failed")
  let player = Player(entity)
  let name = player.getNameTag() & AgentServerCommands.agentNameSuffix
  let existing = player.getAgent()
  if existing != nil:
    existing.setNameTag(name)
    output.bag.json["wasSpawned"] = toJson(false)
    existing.tryFireCreateEvent(player)
    return mcSuccess
  let pos = player.getPos()
  let low = player.aabb.min.y
  let fx = floor(pos.x)
  let fy = floor(low)
  let fz = floor(pos.z)
  let spawn = Vec3(x: fx + 0.5'f32, y: fy, z: fz + 0.5'f32)
  let region = origin.getRegion()
  if region == nil or not region.hasBlock(initBlockPos(spawn)):
    return agentFail(output, "commands.agent.createagent.failed")
  var id = EntityUniqueID(id: -1)
  let spawned = MinecraftObjectLayer().spawnEntityAt(region, initBlockPos(spawn), EntityType(0x138), id)
  if spawned == nil:
    return agentFail(output, "commands.agent.createagent.failed")
  let agent = Agent(spawned)
  player.setAgent(agent)
  let at = agent.getPos()
  agent.setPos(Vec3(x: at.x + 0.5'f32, y: at.y, z: 0.5'f32 + at.z))
  agent.setOwner(player.getUniqueID())
  agent.setNameTag(name)
  output.bag.json["wasSpawned"] = toJson(true)
  agent.tryFireCreateEvent(player)
  mcSuccess

proc tpagentDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = origin.getEntity()
  if entity != nil:
    let player = Player(entity)
    let pos = player.getPos()
    let low = player.aabb.min.y
    let fx = floor(pos.x)
    let fy = floor(low)
    let fz = floor(pos.z)
    let target = Vec3(x: fx + 0.5'f32, y: fy, z: 0.5'f32 + fz)
    let agent = player.getAgent()
    if agent != nil:
      let level = player.getLevel()
      let id = agent.getUniqueID()
      if level.moveAutonomousEntityTo(target, id, player.getRegion()) != nil:
        return mcSuccess
  agentFail(output, "commands.agent.tpagent.failed")

directionLambda(moveDefault, AgentCommandsMoveCommand, "commands.agent.move.failed")

proc turnDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  withAgent(origin, output, "commands.agent.turn.failed", player, agent)
  let direction = parseDirection(stringMember(input.bag.json, "direction"))
  if (direction or 1'u8) != 5:
    return agentFail(output, "commands.agent.turn.failed")
  let command = AgentCommandsTurnCommand()
  construct(command, player, agent.getAgentCommandComponent(), AgentCommandsDirection(direction))
  queueCommand(agent.getAgentCommandComponent(), command, output, "commands.agent.turn.failed")

directionLambda(attackDefault, AgentCommandsAttackCommand, "commands.agent.attack.failed")
directionLambda(destroyDefault, AgentCommandsDestroyCommand, "commands.agent.destroy.failed")

proc dropDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  withAgent(origin, output, "commands.agent.drop.failed", player, agent)
  let slot = intMember(input.bag.json, "slotNum")
  let quantity = intMember(input.bag.json, "quantity")
  let direction = parseDirection(stringMember(input.bag.json, "direction"))
  let command = AgentCommandsDropCommand()
  construct(command, player, agent.getAgentCommandComponent(), slot -% 1, quantity, AgentCommandsDirection(direction))
  queueCommand(agent.getAgentCommandComponent(), command, output, "commands.agent.drop.failed")

directionLambda(dropallDefault, AgentCommandsDropAllCommand, "commands.agent.dropall.failed")
directionLambda(inspectDefault, AgentCommandsInspectCommand, "commands.agent.inspect.failed")
directionLambda(inspectdataDefault, AgentCommandsInspectDataCommand, "commands.agent.inspectdata.failed")
directionLambda(detectDefault, AgentCommandsDetectCommand, "commands.agent.detect.failed")
directionLambda(detectredstoneDefault, AgentCommandsDetectRedstoneCommand, "commands.agent.detectredstone.failed")

proc transferDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  withAgent(origin, output, "commands.agent.transfer.failed", player, agent)
  let source = intMember(input.bag.json, "srcSlotNum")
  let quantity = intMember(input.bag.json, "quantity")
  let target = intMember(input.bag.json, "dstSlotNum")
  if cast[uint32](quantity -% 1) > 0x3f'u32 or cast[uint32](source -% 1) > 0x1a'u32 or cast[uint32](target -% 1) > 0x1a'u32:
    return agentFail(output, "commands.agent.transfer.failed")
  let command = AgentCommandsTransferToCommand()
  construct(command, player, agent.getAgentCommandComponent(), source - 1, quantity, target - 1)
  queueCommand(agent.getAgentCommandComponent(), command, output, "commands.agent.transfer.failed")

proc collectDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  withAgent(origin, output, "commands.agent.collect.failed", player, agent)
  let component = agent.getAgentCommandComponent()
  let name = stringMember(input.bag.json, "item")
  var item = initItemInstance()
  if name.len == 0:
    return agentFail(output, "commands.agent.collect.failed")
  var specification = 1'i32
  if name != "all":
    item = CommandUtils.createItemInstance(name, 1, 0)
    if item.isNull():
      return agentFail(output, "commands.agent.collect.failed")
    specification = 0
  let command = AgentCommandsCollectCommand()
  construct(command, player, agent.getAgentCommandComponent(), item.getId(), AgentCommandsCollectCommandCollectionSpecification(specification))
  queueCommand(component, command, output, "commands.agent.collect.failed")

proc placeDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  withAgent(origin, output, "commands.agent.place.failed", player, agent)
  let component = agent.getAgentCommandComponent()
  let storage = agent.getContainerComponent()
  let slot = intMember(input.bag.json, "slotNum")
  let direction = parseDirection(stringMember(input.bag.json, "direction"))
  if storage == nil or storage.container == nil:
    return agentFail(output, "commands.agent.place.failed")
  let item = storage.container.getItem(slot -% 1)
  let command = AgentCommandsPlaceCommand()
  construct(command, player, agent.getAgentCommandComponent(), item, slot -% 1, AgentCommandsDirection(direction))
  queueCommand(component, command, output, "commands.agent.place.failed")

proc tillDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  withAgent(origin, output, "commands.agent.till.failed", player, agent)
  let component = agent.getAgentCommandComponent()
  let direction = parseDirection(stringMember(input.bag.json, "direction"))
  let command = AgentCommandsTillCommand()
  construct(command, player, agent.getAgentCommandComponent(), "diamond_hoe", AgentCommandsDirection(direction))
  queueCommand(component, command, output, "commands.agent.till.failed")

template withAgentSlot(input, output: CommandPropertyBag, agent: Agent, failKey: string, item: untyped) =
  let storage = agent.getContainerComponent()
  var slot = intMember(input.bag.json, "slotNum")
  if slot == 0:
    slot = agent.getSelectedSlot() +% 1
  else:
    if not agent.isValidSlotNum(slot -% 1):
      return agentFail(output, failKey)
    if storage == nil or storage.container == nil:
      return agentFail(output, failKey)
  let item = storage.container.getItem(slot -% 1)

proc getitemcountDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  withAgent(origin, output, "commands.agent.getitemcount.failed", player, agent)
  let component = agent.getAgentCommandComponent()
  withAgentSlot(input, output, agent, "commands.agent.getitemcount.failed", item)
  var count = 0'i32
  if item.valid and item.item != nil and not item.isNull():
    count = int32(item.count)
  let command = AgentCommandsGetItemCountCommand()
  construct(command, player, agent.getAgentCommandComponent(), count)
  queueCommand(component, command, output, "commands.agent.getitemcount.failed")

proc getitemspaceDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  withAgent(origin, output, "commands.agent.getitemspace.failed", player, agent)
  let component = agent.getAgentCommandComponent()
  withAgentSlot(input, output, agent, "commands.agent.getitemspace.failed", item)
  var count = 0'i32
  var space = 0x40'i32
  if item.valid and item.item != nil and not item.isNull():
    count = int32(item.count)
    space = int32(item.getMaxStackSize())
  let command = AgentCommandsGetItemSpaceCommand()
  construct(command, player, agent.getAgentCommandComponent(), count, space)
  queueCommand(component, command, output, "commands.agent.getitemspace.failed")

proc getitemdetailDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  withAgent(origin, output, "commands.agent.getitemdetail.failed", player, agent)
  let component = agent.getAgentCommandComponent()
  withAgentSlot(input, output, agent, "commands.agent.getitemdetail.failed", item)
  let command = AgentCommandsGetItemDetailsCommand()
  construct(command, player, agent.getAgentCommandComponent(), item)
  queueCommand(component, command, output, "commands.agent.getitemdetail.failed")
proc setupStandardServer(T: typedesc[AgentServerCommands], minecraft: Minecraft, description: string) {.impl: "agentservercommands_setupStandardServer".} =
  let commands = minecraft.getCommands()
  commands[].registerSingleStepCommand("createagent", 1, "default", CommandType(3), createagentDefault)
  commands[].registerSingleStepCommand("tpagent", 1, "default", CommandType(3), tpagentDefault)
  commands[].registerSingleStepCommand("move", 1, "default", CommandType(3), moveDefault)
  commands[].registerSingleStepCommand("turn", 1, "default", CommandType(3), turnDefault)
  commands[].registerSingleStepCommand("attack", 1, "default", CommandType(3), attackDefault)
  commands[].registerSingleStepCommand("destroy", 1, "default", CommandType(3), destroyDefault)
  commands[].registerSingleStepCommand("drop", 1, "default", CommandType(3), dropDefault)
  commands[].registerSingleStepCommand("dropall", 1, "default", CommandType(3), dropallDefault)
  commands[].registerSingleStepCommand("inspect", 1, "default", CommandType(3), inspectDefault)
  commands[].registerSingleStepCommand("inspectdata", 1, "default", CommandType(3), inspectdataDefault)
  commands[].registerSingleStepCommand("detect", 1, "default", CommandType(3), detectDefault)
  commands[].registerSingleStepCommand("detectredstone", 1, "default", CommandType(3), detectredstoneDefault)
  commands[].registerSingleStepCommand("transfer", 1, "default", CommandType(3), transferDefault)
  commands[].registerSingleStepCommand("collect", 1, "default", CommandType(3), collectDefault)
  commands[].registerSingleStepCommand("place", 1, "default", CommandType(3), placeDefault)
  commands[].registerSingleStepCommand("till", 1, "default", CommandType(3), tillDefault)
  commands[].registerSingleStepCommand("getitemcount", 1, "default", CommandType(3), getitemcountDefault)
  commands[].registerSingleStepCommand("getitemspace", 1, "default", CommandType(3), getitemspaceDefault)
  commands[].registerSingleStepCommand("getitemdetail", 1, "default", CommandType(3), getitemdetailDefault)
