import api
import game/commands/commandstypes
import game/components/componentstypes

proc closeWebsocket(game: MinecraftGame): MCRESULT {.raises: [].} =
  game.getAutomationClient().disconnect()
  mcSuccess

proc setupStartMenuScreen(T: typedesc[ClientCommands], a0: var MinecraftCommands, a1: MinecraftGame) {.impl: "clientcommands_setupStartMenuScreen".} =
  let a1 {.cursor.} = a1
  a0.loadCommandsFromFile("pregame", false, true)
  a0.registerSingleStepCommand("closewebsocket", 1, "default", CommandType(1),
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      closeWebsocket(a1))

proc stringArg(json: JsonValue, name: string, default: string): string =
  result = default
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isString():
      result = value.asString("")

proc intArg(json: JsonValue, name: string, default: int32): int32 =
  result = default
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isInt() or value.isUInt():
      result = value.asInt(0)

proc setOutput(output: CommandPropertyBag, name: string, value: JsonValue) =
  output.bag.json.mget(name) = value

proc helpByName(commands: ptr MinecraftCommands, version: int32, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let name = stringArg(input.bag.json, "command", Util.EMPTY_STRING)
  let info = commands[].getParser().getCommandIntellisenseInformation(origin, name)
  let command = commands[].getCommand(name, 0)
  if not info.valid or command == nil:
    CommandUtils.errorMessage(output, "commands.generic.notFound", @[])
    return mcExecutionFail
  var usage = ""
  for item in info.items:
    if usage.len != 0:
      usage.add Util.NEW_LINE
    usage.add "- " & item.text
  if version == 1:
    let title = ColorFormat.DARK_GREEN & name & ":\n"
    setOutput(output, "body", toJson(title & I18n.get("commands.generic.usage", @[Util.NEW_LINE & usage])))
  else:
    setOutput(output, "command", toJson(ColorFormat.YELLOW & name & ":"))
    setOutput(output, "description", toJson(ColorFormat.YELLOW & "%" & command.description))
    setOutput(output, "usage", toJson(usage))
  mcSuccess

proc helpByPage(commands: ptr MinecraftCommands, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  var lines: seq[string]
  for name in commands[].getParser().getAlphabeticalLookup(origin):
    let info = commands[].getParser().getCommandIntellisenseInformation(origin, name)
    for item in info.items:
      lines.add item.text
  let count = int32(lines.len)
  var pageCount = count div 7 + int32(ord(count mod 7 != 0))
  if pageCount <= 0:
    pageCount = 1
  let wanted = intArg(input.bag.json, "page", 1)
  var page = 1'i32
  if wanted > 0:
    page = wanted
  if wanted > pageCount:
    page = pageCount
  let last = min(page * 7, count)
  setOutput(output, "page", toJson(page))
  setOutput(output, "pageCount", toJson(pageCount))
  var body = ""
  for i in page * 7 - 7 ..< last:
    if body.len != 0:
      body.add Util.NEW_LINE
    body.add lines[i]
  setOutput(output, "body", toJson(body))
  mcSuccess

proc wsServer(player: LocalPlayer, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let client = player.getClientInstance().getAutomationClient()
  let requested = stringArg(output.bag.json, "requestedUri", Util.EMPTY_STRING)
  if requested.len != 0:
    if client.isReady():
      return mcCommandStepDone
    if client.isConnecting():
      return mcCommandExecIncomplete
    CommandUtils.errorMessage(output, "commands.wsserver.request.failed", @[requested])
    return mcExecutionFail
  let serverUri = stringArg(input.bag.json, "serverUri", Util.EMPTY_STRING)
  if serverUri.len != 0:
    case client.connect(serverUri)
    of 0:
      CommandUtils.errorMessage(output, "commands.wsserver.request.failed", @[serverUri])
      return mcExecutionFail
    of 2:
      CommandUtils.errorMessage(output, "commands.wsserver.request.existing", @[])
      return mcExecutionFail
    of 3:
      setOutput(output, "requestedUri", toJson(serverUri))
      return mcCommandExecIncomplete
    else:
      discard
  CommandUtils.errorMessage(output, "commands.wsserver.invalid.url", @[])
  mcExecutionFail

proc enableEncryption(game: MinecraftGame, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let publicKey = stringArg(input.bag.json, "publicKey", "")
  let salt = stringArg(input.bag.json, "salt", "")
  var reply = ""
  let client = game.getAutomationClient()
  if client.dhKeyExchange(origin.getRequestId(), publicKey, salt, reply):
    setOutput(output, "publicKey", toJson(reply))
    return mcSuccess
  CommandUtils.errorMessage(output, reply, @[])
  mcExecutionFail

proc eduClientInfo(player: LocalPlayer, identity: ptr ActiveDirectoryIdentity, isHost: bool, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  setOutput(output, "tenantId", toJson(if identity != nil: identity.tenantId else: ""))
  setOutput(output, "isHost", toJson(isHost))
  setOutput(output, "hostuuid", toJson(if isHost: player.uuid.asString() else: ""))
  setOutput(output, "playersessionuuid",
    toJson(if player.getEventing() != nil: player.getEventing().getPlayerSessionId() else: ""))
  setOutput(output, "companionProtocolVersion", toJson(SharedConstants.CompanionAppProtocolVersion))
  mcSuccess

proc setupStandard(T: typedesc[ClientCommands], a0: var MinecraftCommands, a1: MinecraftGame, a2: MceTextureGroup, a3: var LevelArchiver, a4: GameMode, a5: bool, a6: ptr ActiveDirectoryIdentity) {.impl: "clientcommands_setupStandard".} =
  let commands = addr a0
  let kind = CommandType(2)
  a0.loadCommandsFromFile("client-only", false, false)
  let a1 {.cursor.} = a1
  let player {.cursor.} = a1.getPrimaryLocalPlayer()
  a0.registerSingleStepCommand("help", 1, "byName", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      helpByName(commands, 1, origin, input, output))
  a0.registerSingleStepCommand("help", 2, "byName", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      helpByName(commands, 2, origin, input, output))
  a0.registerSingleStepCommand("help", 1, "byPage", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      helpByPage(commands, origin, input, output))
  a0.registerSingleStepCommand("help", 2, "byPage", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      helpByPage(commands, origin, input, output))
  a0.registerMultiStepCommand("wsserver", 1, "default", kind, 1,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      wsServer(player, input, output))
  a0.registerSingleStepCommand("closewebsocket", 1, "default", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      player.getClientInstance().getAutomationClient().disconnect()
      mcSuccess)
  a0.registerSingleStepCommand("enableencryption", 1, "default", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      enableEncryption(a1, origin, input, output))
  a0.registerSingleStepCommand("geteduclientinfo", 1, "default", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      eduClientInfo(player, a6, a5, output))
  a0.registerSingleStepCommand("getlocalplayername", 1, "default", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      setOutput(output, "localplayername", toJson(player.getNameTag()))
      mcSuccess)
  a0.registerSingleStepCommand("code", 1, "default", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      AppPlatform.singleton().launchUri("codeconnection://")
      mcSuccess)
  a0.registerSingleStepCommand("position", 1, "default", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      let shown = not player.getClientInstance().getDisplayPosition()
      player.getClientInstance().setDisplayPosition(shown)
      MinecraftEventing.fireEventPositionCommand(player, shown)
      mcSuccess)
  a0.registerSingleStepCommand("classroommode", 1, "default", kind,
    proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
      AppPlatform.singleton().launchUri("classroommode://")
      mcSuccess)

proc setupProfiling(T: typedesc[ClientCommands], a0: var MinecraftCommands, a1: Options) {.impl: "clientcommands_setupProfiling".} =
  discard
