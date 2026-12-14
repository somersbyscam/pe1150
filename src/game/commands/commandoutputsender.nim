import api
import game/commands/commandstypes
import game/components/componentstypes

proc destruct(self: CommandOutputSender) {.impl: "commandoutputsender_destruct".} =
  discard

proc construct(self: CommandOutputSender, automationClient: AutomationAutomationClient) {.impl: "commandoutputsender_construct".} =
  self.automationClient = automationClient

proc consoleLine(text: string) =
  discard libcPuts(text)

proc send(self: CommandOutputSender, overload: CommandOverload, context: CommandContext) {.impl: "commandoutputsender_send".} =
  let receiver = context.getCommandOrigin().getOutputReceiver()
  let kind = receiver.getOriginType()
  if kind == cotBlock or kind == cotMinecartBlock:
    self.sendCommandBlockType(overload, context, BlockCommandOrigin(receiver))
    return
  if kind != cotDedicatedServer:
    return
  let output = context.output
  let status = outputStatus(output)
  if not status.isSuccess():
    consoleLine(CommandStringErrorFormatter_format(newCommandStringErrorFormatter(overload), output, false))
  elif status == mcCommandRequestInitiated:
    consoleLine(I18n.get("commands.generic.async.initiated", @[context.commandName, $context.step]))
  else:
    var lines: seq[string]
    Util.splitString(overload.formatter.format(output, false), '\n', lines)
    for line in lines:
      consoleLine(line)
  self.sendOverWebsocket(overload, context)

proc sendOverWebsocket(self: CommandOutputSender, overload: CommandOverload, context: CommandContext) {.impl: "commandoutputsender_sendOverWebsocket".} =
  let receiver = context.getCommandOrigin().getOutputReceiver()
  let output = context.output
  var json = output.bag.toJsonValue()
  let known = overload.getOutputParameters()
  let names = json.getMemberNames()

  let status = initMCRESULT(json.mget("statusCode").asInt(mcSuccess.getFullCode()))
  if not status.isSuccess():
    let formatter = newCommandStringErrorFormatter(overload)
    json.mget("statusMessage") = toJson(CommandStringErrorFormatter_format(formatter, output, false))
  for name in names:
    var keep = false
    for param in known:
      if param.name == name:
        keep = true
        break
    if keep or name == "statusCode" or name == "statusMessage" or name == "newVersionAvailable" or name == "lastStep":
      continue
    discard json.removeMember(name)
  if not status.isSuccess():
    self.automationClient.send(AutomationResponse.slashCommand(receiver.getRequestId(), json))
  elif status == mcCommandRequestInitiated:
    self.automationClient.send(AutomationResponse.slashCommandInitiated(receiver.getRequestId()))
  else:
    let text = overload.formatter.format(output, false)
    if text.len != 0:
      json.mget("statusMessage") = toJson(text)
    self.automationClient.send(AutomationResponse.slashCommand(receiver.getRequestId(), json))

proc sendCommandBlockType(self: CommandOutputSender, overload: CommandOverload, context: CommandContext, origin: BlockCommandOrigin) {.impl: "commandoutputsender_sendCommandBlockType".} =
  let level = origin.getLevel()
  let commandBlock = origin.getBaseCommandBlock()
  if level == nil or commandBlock == nil:
    return
  let output = context.output
  var formatted = ""
  var successCount = 0'i32
  let status = outputStatus(output)
  if not status.isSuccess():
    formatted = CommandStringErrorFormatter_format(newCommandStringErrorFormatter(overload), output, false)
  elif status == mcCommandRequestInitiated:
    formatted = I18n.get("commands.generic.async.initiated", @[context.commandName])
  else:
    formatted = overload.formatter.format(output, false)
    successCount = 1
    if not output.bag.json.isNull() and output.bag.json.isObject():
      let count = output.bag.json.cget("successCount")
      if count.isInt() or count.isUInt():
        successCount = count.asInt(0)
  commandBlock[].setFormattedOutput(formatted)
  commandBlock[].setSuccessCount(successCount)
  if status.isSuccess() and formatted.len != 0 and level.getGameRules().getBool(GameRules.COMMAND_BLOCK_OUTPUT):
    let name = commandBlock[].getName()
    level.forEachPlayer(proc (player: Player): bool =

      if (int32(player.getPermissions()) and 0xff) >= 2:
        player.displayLocalizableMessage(ColorFormat.GRAY & ColorFormat.ITALIC & "[" & name & ": " & formatted & "]", @[], false)
      true)

proc isValidOutput(self: CommandOutputSender, overload: CommandOverload, output: CommandPropertyBag): bool {.impl: "commandoutputsender_isValidOutput".} =
  for param in overload.getOutputParameters():
    if not output.bag.has(param.name) and param.kind != cptResultList:
      return false
  true
