import api
import game/commands/commandstypes

proc construct(self: ClientCommandOutputSender, automationClient: AutomationAutomationClient, guiData: GuiData) {.impl: "clientcommandoutputsender_construct".} =
  construct(CommandOutputSender(self), automationClient)
  self.guiData = guiData

proc send(self: ClientCommandOutputSender, overload: CommandOverload, context: CommandContext) {.impl: "clientcommandoutputsender_send".} =
  let receiver = context.getCommandOrigin().getOutputReceiver()
  case receiver.getOriginType()
  of cotPlayer:
    let level = receiver.getLevel()
    if level == nil:
      return
    let entity = receiver.getEntity()
    if entity == nil:
      return
    let player = Player(entity)
    let feedback = level.getGameRules().getBool(GameRules.SEND_COMMAND_FEEDBACK)
    let output = context.output
    let status = outputStatus(output)
    if not status.isSuccess():
      let text = CommandStringErrorFormatter_format(newCommandStringErrorFormatter(overload), output, false)
      player.displayLocalizableMessage(ColorFormat.RED & text, @[], false)
    elif status == mcCommandRequestInitiated:
      if not feedback:
        return
      player.displayLocalizableMessage(
        I18n.get("commands.generic.async.initiated", @[context.commandName, $context.step]), @[], false)
    else:
      if not feedback:
        return
      var lines: seq[string]
      Util.splitString(overload.formatter.format(output, true), '\n', lines)
      for line in lines:
        player.displayLocalizableMessage(line, @[], overload.outputToSpeech)
  of cotDevConsole:
    let output = context.output
    let status = outputStatus(output)
    if not status.isSuccess():
      let text = CommandStringErrorFormatter_format(newCommandStringErrorFormatter(overload), output, false)
      self.guiData.displayDevConsoleMessage(ColorFormat.RED & text)
    elif status == mcCommandRequestInitiated:
      self.guiData.displayDevConsoleMessage(
        I18n.get("commands.generic.async.initiated", @[context.commandName, $context.step]))
    else:
      var lines: seq[string]
      Util.splitString(overload.formatter.format(output, false), '\n', lines)
      for line in lines:
        self.guiData.displayDevConsoleMessage(line)
  of cotAutomationPlayer, cotClientAutomation:
    self.sendOverWebsocket(overload, context)
  of cotGameArgument:

    let output = context.output
    let status = outputStatus(output)
    if not status.isSuccess():
      discard CommandStringErrorFormatter_format(newCommandStringErrorFormatter(overload), output, false)
    else:
      var lines: seq[string]
      Util.splitString(overload.formatter.format(output, false), '\n', lines)
  else:
    discard

proc destruct(self: ClientCommandOutputSender) {.impl: "clientcommandoutputsender_destruct".} =
  discard
