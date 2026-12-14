import api
import game/commands/commandstypes
import game/components/componentstypes

proc isOtherTarget(self: CommandCoordinator, id: NetworkIdentifier): bool =
  let local = self.minecraft.getNetworkHandler().getLocalNetworkId()
  (id.idType != local.idType or not id.equalsTypeData(local)) and not id.isUnassigned()

proc construct(self: var CommandCoordinator, minecraft: Minecraft) {.impl: "commandcoordinator_construct".} =
  self.minecraft = minecraft

proc execInit(self: var CommandCoordinator, context: CommandContext, kind: CommandType): MCRESULT {.impl: "commandcoordinator_execInit".} =
  let level = self.minecraft.getLevel()
  if level != nil and uint8(kind) != 2:
    if level.isClientSide():
      let packet = newCommandStepPacket(context)
      level.getPacketSender().send(packet)
      return mcSuccess
  discard self.minecraft.getCommands()[].executeCommand(context)
  mcSuccess

proc execContinuation(self: var CommandCoordinator, context: CommandContext) {.impl: "commandcoordinator_execContinuation".} =
  let level = self.minecraft.getLevel()
  if level == nil:
    if context.getCommandOrigin().getOriginType() == cotClientAutomation:
      if context.isDone:
        self.minecraft.getCommands()[].sendOutput(context)
      return
    if context.getCommandOrigin().getOriginType() != cotDevConsole or not context.isDone:
      return
    self.minecraft.getCommands()[].sendOutput(context)
  else:
    if self.isOtherTarget(context.sourceId):
      let packet = newCommandStepPacket(context)
      level.getPacketSender().send(context.sourceId, packet)
      return
    if not context.isDone:
      discard self.minecraft.getCommands()[].executeCommand(context)
      return
    self.minecraft.getCommands()[].sendOutput(context)

proc execError(self: var CommandCoordinator, context: CommandContext) {.impl: "commandcoordinator_execError".} =
  let level = self.minecraft.getLevel()
  if level == nil:
    if context.getCommandOrigin().getOriginType() != cotClientAutomation:
      return
  else:
    if self.isOtherTarget(context.sourceId) and not level.isClientSide():
      let packet = newCommandStepPacket(context)
      level.getPacketSender().send(context.sourceId, packet)
      return
  self.minecraft.getCommands()[].sendOutput(context)

proc execAsyncCommandStartedMessage(self: var CommandCoordinator, context: CommandContext) {.impl: "commandcoordinator_execAsyncCommandStartedMessage".} =
  context.output.bag.json.mget("statusCode") = toJson(mcCommandRequestInitiated.getFullCode())
  let level = self.minecraft.getLevel()
  if level == nil:
    if context.getCommandOrigin().getOriginType() != cotClientAutomation:
      return
  else:
    if self.isOtherTarget(context.unk9c):
      let packet = newCommandStepPacket(context)
      level.getPacketSender().send(context.unk9c, packet)
      return
  self.minecraft.getCommands()[].sendOutput(context)
