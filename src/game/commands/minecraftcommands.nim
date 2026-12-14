import api
import game/commands/commandstypes
import game/components/componentstypes

proc construct(self: var MinecraftCommands, minecraft: Minecraft, automationClient: AutomationAutomationClient) {.impl: "minecraftcommands_construct".} =
  self.coordinator = nil
  self.outputSender = nil
  self.parser = nil
  self.chatPermissionsCallback = proc (): bool {.closure, raises: [].} = true
  self.taskGroup = newTaskGroup(WorkerPool.MAIN_THREAD[], "MinecraftCommands")
  self.maxQueueSize = 100
  self.pendingCount = 0
  self.coordinator = new CommandCoordinator
  self.coordinator[] = initCommandCoordinator(minecraft)
  self.outputSender = newCommandOutputSender(automationClient)
  self.parser = newCommandParser(minecraft)

proc loadCommandsFromFile(self: var MinecraftCommands, path: string, a1: bool, a2: bool) {.impl: "minecraftcommands_loadCommandsFromFile".} =
  self.parser.loadCommandsFromFile(path, a1, a2)

proc loadCommandsFromString(self: var MinecraftCommands, json: string, a1: bool, a2: bool) {.impl: "minecraftcommands_loadCommandsFromString".} =
  self.parser.loadCommandsFromString(json, a1, a2)

proc registerSingleStepCommand(self: var MinecraftCommands, name: string, version: int32, overloadName: string, kind: CommandType, callback: CommandCallback) {.impl: "minecraftcommands_registerSingleStepCommand".} =
  self.registerMultiStepCommand(name, version, overloadName, kind, 0, callback)

proc registerMultiStepCommand(self: var MinecraftCommands, name: string, version: int32, overloadName: string, kind: CommandType, step: uint8, callback: CommandCallback) {.impl: "minecraftcommands_registerMultiStepCommand".} =
  let command = self.parser.getCommand(name, uint8(version and 0xff))
  if command != nil:
    let overload = command.getCommandOverload(overloadName)
    if overload != nil:
      command.setType(step, kind)
      if overload.getCallback(step) == nil:
        overload.setCallback(step, callback)

proc validateChatPerms(self: MinecraftCommands, command: Command, origin: CommandOrigin, error: var string): MCRESULT {.impl: "minecraftcommands_validateChatPerms".} =
  if command.unk15[1] == 0 and command.unk15[2] == 0:
    return mcSuccess
  if self.chatPermissionsCallback == nil:
    raiseAssert "bad function call"
  if not self.chatPermissionsCallback():
    return self.locErrorResult(mcNoChatPermissions, error)
  if command.unk15[2] != 0 and not origin.hasTellPerms():
    return self.locErrorResult(mcChatMuted, error)
  if command.unk15[1] != 0 and not origin.hasChatPerms():
    return self.locErrorResult(mcChatMuted, error)
  mcSuccess

proc locErrorResult(self: MinecraftCommands, res: MCRESULT, error: var string): MCRESULT {.impl: "minecraftcommands_locErrorResult".} =
  discard self.errorResult(res, error)
  error = I18n.get(error)
  res

proc requestCommandExecution(self: MinecraftCommands, origin: CommandOrigin, command: string, error: var string): MCRESULT {.impl: "minecraftcommands_requestCommandExecution".} =
  let output = newCommandPropertyBag(jsonNull())
  let input = newCommandPropertyBag(jsonNull())
  var json = jsonNull()
  var res = self.parser.isValidSlashCommand(origin, command)
  if not res.isSuccess():
    return self.locErrorResult(res, error)
  let name = self.parser.getCommandName(origin, command)
  self.parser.getCommandJsonFromSlashCommand(origin, command, json)
  var cmd: Command = nil
  res = self.parser.getCommand(name, 0, cmd)
  if not res.isSuccess():
    return self.locErrorResult(res, error)
  let overloadName = json["overload"].asString()
  let overload = cmd.getCommandOverload(overloadName)
  if overload == nil:
    return self.locErrorResult(mcCommandNotFound, error)
  let perms = self.validateChatPerms(cmd, origin, error)
  if perms != mcSuccess:
    return perms
  res = CommandPayloadParser.parseParameters(origin, json, overload.getInputParameters(), input)
  if not res.isSuccess():
    return self.locErrorResult(res, error)
  let sourceId = origin.getSourceId()
  let context = newCommandContext(name, overloadName, 0, origin, input, output)
  context.setSourceId(sourceId)
  res = self.coordinator[].execInit(context, cmd.commandType)
  if not res.isSuccess():
    return self.locErrorResult(res, error)
  res

proc requestCommandExecution(self: MinecraftCommands, origin: CommandOrigin, json: JsonValue, a2: bool, error: var string): MCRESULT {.impl: "minecraftcommands_requestCommandExecutionV2".} =
  let output = newCommandPropertyBag(jsonNull())
  var name = ""
  var version = 0'u8
  var overloadName = ""
  var res = CommandPayloadParser.parseHeader(json, name, version, overloadName)
  if not res.isSuccess():
    return self.locErrorResult(res, error)
  var cmd: Command = nil
  res = self.parser.getCommand(name, version, cmd)
  if not res.isSuccess():
    return self.locErrorResult(res, error)
  let overload = cmd.getCommandOverload(overloadName)
  if overload == nil:
    return self.locErrorResult(mcCommandNotFound, error)
  let perms = self.validateChatPerms(cmd, origin, error)
  if perms != mcSuccess:
    return perms
  if a2 and not origin.canRunCommand(cmd):
    return self.locErrorResult(mcEncryptionRequired, error)
  let input = newCommandPropertyBag(jsonNull())
  res = CommandPayloadParser.parseParameters(origin, json, overload.getInputParameters(), input)
  if not res.isSuccess():
    return self.locErrorResult(res, error)
  let sourceId = origin.getSourceId()
  let context = newCommandContext(name, overloadName, version, origin, input, output)
  context.setSourceId(sourceId)
  res = self.coordinator[].execInit(context, cmd.commandType)
  if not res.isSuccess():
    return self.locErrorResult(res, error)
  res

proc executeCommand(self: var MinecraftCommands, context: CommandContext): MCRESULT {.impl: "minecraftcommands_executeCommand".} =
  var res = mcSuccess
  context.output.bag.json.mget("successCount") = toJson(0'i32)
  var cmd: Command = nil
  res = self.parser.getCommand(context.commandName, context.version, cmd)
  if not res.isSuccess():
    return self.errorResult(res, context)
  if res == mcNewCommandVersionAvailable:
    context.output.bag.json.mget("newVersionAvailable") = toJson(true)
  let overload = cmd.getCommandOverload(context.overloadName)
  if overload == nil:
    return self.errorResult(mcCommandNotFound, context)
  if not context.getCommandOrigin().canRunCommand(cmd):
    return self.errorResult(mcInvalidCommandContext, context)
  if not self.parser.originHasPermissions(context.getCommandOrigin(), context.commandName):
    return self.errorResult(mcNotEnoughPermissions, context)
  let parser = self.parser
  res = CommandPayloadParser.validateParameters(context.input, overload,
    proc (a: string, b: string): bool {.closure, raises: [].} =
      parser.isValidStringEnum(context.getCommandOrigin(), a, b))
  if not res.isSuccess():
    return self.errorResult(res, context)
  if context.step == 0:
    context.unk9c = context.sourceId
  let callback = overload.getCallback(context.step)
  if callback == nil:
    return self.errorResult(mcCommandNotFound, context)
  inc self.pendingCount
  var res2 = mcSuccess
  self.checkStepOrder(context, res2)
  if not (res2 != mcSuccess) and self.maxQueueSize <= self.pendingCount:
    res2 = mcTooManyPendingRequests
    self.setErrorResult(res2, context)
  var count = 0'i32
  if res2 == mcSuccess:
    let idx = cast[int32](overload.getMainTargetParameterIdx())
    var name = ""
    var plain = idx < 0
    if not plain:
      let params = overload.getInputParameters()
      name = params[idx].name
      if not context.input.bag.has(name):
        if params[idx].optional:
          plain = true
      else:
        var target = CommandTarget.getCommandTarget(context.getCommandOrigin(), context.input, name)
        target.setIncludeDeadPlayers(params[idx].targetData.unk2 != 0)
        if target.getMatchCount() < 1:
          res2 = mcNoTargetsFound
          self.setErrorResult(res2, context)
        else:
          var it = target.begin()
          let finish = target.`end`()
          var failNoMsg = 0'i32
          while it != finish:
            context.setInputTarget(name, `*`(it).getUniqueID())
            let r = callback(context.getCommandOrigin(), context.input, context.output)
            if r.isSuccess():
              inc count
            elif r == mcFailWithoutFailMsg:
              inc failNoMsg
            elif r == mcAllTargetsWillFail:
              count = 0
              break
            it.incr()
          res2 = if count > 0 or failNoMsg > 0: mcSuccess else: mcExecutionFail
          context.output.bag.json.mget("statusCode") = toJson(res2.getFullCode())
    if plain:
      res2 = callback(context.getCommandOrigin(), context.input, context.output)
      context.output.bag.json.mget("statusCode") = toJson(res2.getFullCode())
      count = int32(res2.isSuccess())
  context.output.bag.json.mget("successCount") = toJson(count)
  if res2 == mcCommandExecIncomplete:
    self.coordinator[].execAsyncCommandStartedMessage(context)
    let selfPtr = addr self
    self.taskGroup.queue(
      proc (): bool {.closure, raises: [].} = selfPtr[].executeAsyncCommand(context, callback) != 0,
      nil,
      1, -1)
  else:
    self.onCommandDone(res2, context)
  res

proc errorResult(self: MinecraftCommands, res: MCRESULT, context: CommandContext): MCRESULT {.impl: "minecraftcommands_errorResult".} =
  var message = ""
  discard self.errorResult(res, message)
  context.output.bag.json.mget("statusCode") = toJson(res.getFullCode())
  context.output.bag.json.mget("statusMessage") = toJson(message)
  self.coordinator[].execError(context)
  res

proc checkStepOrder(self: MinecraftCommands, context: CommandContext, res: var MCRESULT) {.impl: "minecraftcommands_checkStepOrder".} =
  var lastStep = -1'i32
  if not context.output.bag.json.isNull() and context.output.bag.json.isObject():
    let value = context.output.bag.json.cget("lastStep")
    if value.isInt() or value.isUInt():
      lastStep = value.asInt(0)
  if lastStep != int32(context.step) - 1:
    res = mcCommandStepFail
    self.setErrorResult(res, context)

proc checkQueueSpace(self: var MinecraftCommands, context: CommandContext, res: var MCRESULT) {.impl: "minecraftcommands_checkQueueSpace".} =
  if not (res != mcSuccess) and self.maxQueueSize <= self.pendingCount:
    res = mcTooManyPendingRequests
    self.setErrorResult(res, context)

proc setErrorResult(self: MinecraftCommands, res: MCRESULT, context: CommandContext) {.impl: "minecraftcommands_setErrorResult".} =
  var message = ""
  discard self.errorResult(res, message)
  context.output.bag.json.mget("statusCode") = toJson(res.getFullCode())
  context.output.bag.json.mget("statusMessage") = toJson(message)

proc onCommandDone(self: var MinecraftCommands, res: MCRESULT, context: CommandContext) {.impl: "minecraftcommands_onCommandDone".} =
  if res != mcCommandStepDone:
    if not res.isSuccess():
      self.coordinator[].execError(context)
    else:
      context.done()
      self.coordinator[].execContinuation(context)
  else:
    let kind = context.getCommandOrigin().getOriginType()
    if kind != cotPlayer and kind != cotAutomationPlayer:
      self.setErrorResult(mcInvalidCommandContext, context)
      self.coordinator[].execError(context)
    else:
      context.output.bag.json.mget("lastStep") = toJson(int32(context.step))
      context.nextStep()
      self.coordinator[].execContinuation(context)
  self.pendingCount = self.pendingCount - 1

proc executeAsyncCommand(self: var MinecraftCommands, context: CommandContext, callback: CommandCallback): int32 {.impl: "minecraftcommands_executeAsyncCommand".} =
  let origin = context.getCommandOrigin()
  if callback == nil:
    raiseAssert "bad function call"
  let res = callback(origin, context.input, context.output)
  context.output.bag.json.mget("statusCode") = toJson(res.getFullCode())
  if res == mcCommandExecIncomplete:
    return 0
  context.output.bag.json.mget("successCount") = toJson(int32(res.isSuccess()))
  self.onCommandDone(res, context)
  1

proc validateCommandPerms(self: MinecraftCommands, name: string, version: int32): bool {.impl: "minecraftcommands_validateCommandPerms".} =
  let command = self.parser.getCommand(name, uint8(version and 0xff))
  if command == nil:
    return false
  CommandSenderIdentity.hasPermission(command.permissionLevel)

proc registerChatPermissionsCallback(self: var MinecraftCommands, callback: proc (): bool {.closure, raises: [].}) {.impl: "minecraftcommands_registerChatPermissionsCallback".} =
  self.chatPermissionsCallback = callback

proc getCommand(self: MinecraftCommands, name: string, version: int32): Command {.impl: "minecraftcommands_getCommand".} =
  self.parser.getCommand(name, uint8(version and 0xff))

proc setOutputSender(self: var MinecraftCommands, sender: CommandOutputSender) {.impl: "minecraftcommands_setOutputSender".} =
  self.outputSender = sender

proc sendOutput(self: var MinecraftCommands, context: CommandContext) {.impl: "minecraftcommands_sendOutput".} =
  let command = self.parser.getCommand(context.commandName, context.version)
  if command != nil:
    let overload = command.getCommandOverload(context.overloadName)
    if overload != nil:
      self.outputSender.send(overload, context)

proc routeError(self: var MinecraftCommands, context: CommandContext) {.impl: "minecraftcommands_routeError".} =
  self.coordinator[].execError(context)

proc getParser(self: var MinecraftCommands): CommandParser {.impl: "minecraftcommands_getParser".} =
  self.parser

proc errorResult(self: MinecraftCommands, res: MCRESULT, error: var string): MCRESULT {.impl: "minecraftcommands_errorResultV2".} =
  if res == mcCommandNotFound:
    error = "commands.generic.notFound"
  elif res == mcNotEnoughPermissions:
    error = "commands.generic.permission"
  elif res == mcFailedToParseCommand or res == mcInvalidOverloadSyntax:
    error = "commands.generic.syntax"
  elif res == mcTooManyPendingRequests:
    error = "commands.generic.too.many.requests"
  elif res == mcVersionMismatch:
    error = "commands.generic.version.mismatch"
  elif res == mcMustSpecifyVersion:
    error = "commands.generic.version.missing"
  elif res == mcCommandStepFail:
    error = "commands.generic.step.failed"
  elif res == mcNoChatPermissions:
    error = "permissions.Communications"
  elif res == mcChatMuted:
    error = "permissions.chatmute"
  elif res == mcEncryptionRequired:
    error = "commands.generic.encryption.required"
  elif res == mcInvalidCommandContext:
    error = "commands.generic.invalidcontext"
  elif res == mcNoTargetsFound:
    error = "commands.generic.noTargetMatch"
  else:
    error = "commands.generic.exception"
  res

proc destruct(self: var MinecraftCommands) {.impl: "minecraftcommands_destruct".} =
  self.taskGroup = nil
  self.chatPermissionsCallback = nil
  self.parser = nil
  self.outputSender = nil
  self.coordinator = nil
