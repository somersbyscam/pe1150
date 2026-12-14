import api, serialize
import game/components/componentstypes
import core/util/jsontext

proc construct(self: CommandStepPacket) {.impl: "commandsteppacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.commandName = ""
  self.overloadName = ""
  self.source = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.origin = initCommandOriginData()
  self.inputJson = ""
  self.outputJson = ""

proc construct(self: CommandStepPacket, context: CommandContext) {.impl: "commandsteppacket_constructV2".} =
  self.unk4 = 2
  self.unk8 = 1
  self.commandName = context.commandName
  self.overloadName = context.overloadName
  self.unk14 = context.version
  self.unk15 = context.step
  self.unk16 = context.isDone
  self.source = context.unk9c
  self.origin = context.getCommandOrigin().toCommandOriginData()
  self.inputJson = context.input.bag.toString()
  self.outputJson = context.output.bag.toString()

proc write(self: CommandStepPacket, stream: BinaryStream) {.impl: "commandsteppacket_write".} =
  stream.writeString(self.commandName)
  stream.writeString(self.overloadName)
  stream.writeUnsignedVarInt(uint32(self.unk14))
  stream.writeUnsignedVarInt(uint32(self.unk15))
  stream.writeBool(self.unk16)
  if self.source.isUnassigned():
    stream.writeUnsignedVarInt64(high(uint64))
  else:
    stream.writeUnsignedVarInt64(self.source.guid)
  stream.writeString(self.inputJson)
  stream.writeString(self.outputJson)
  stream.writeCommandOrigin(self.origin)

proc read(self: CommandStepPacket, stream: BinaryStream) {.impl: "commandsteppacket_read".} =
  self.commandName = stream.getString()
  self.overloadName = stream.getString()
  self.unk14 = uint8(stream.getUnsignedVarInt() and 0xff)
  self.unk15 = uint8(stream.getUnsignedVarInt() and 0xff)
  self.unk16 = stream.getBool()
  var guid: RakNetGuid
  guid.g = stream.getUnsignedVarInt64()
  guid.systemIndex = 0xffff
  self.source = initNetworkIdentifier(addr guid)
  self.inputJson = stream.getString()
  self.outputJson = stream.getString()
  self.origin = stream.getCommandOrigin()

proc handle(self: CommandStepPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "commandsteppacket_handle".} =
  callback.handle(source, self)

proc createCommandContext(self: CommandStepPacket, contextType: CommandContextType, level: Level): CommandContext {.impl: "commandsteppacket_createCommandContext".} =
  var input = jsonNull()
  var output = jsonNull()
  var reader = initJsonReader(jsonFeaturesStrictMode())
  if self.inputJson.len != 0:
    discard reader.parse(self.inputJson, input, false)
  if self.outputJson.len != 0:
    discard reader.parse(self.outputJson, output, false)
  let origin = CommandOrigin.fromCommandOriginData(self.origin, level)
  if origin == nil:
    return nil
  newCommandContext(self.commandName, self.overloadName, self.unk14, int32(self.unk15), self.unk16, contextType,
    self.source, origin, input, output)

proc destruct(self: CommandStepPacket) {.impl: "commandsteppacket_destruct".} =
  discard

proc getId(self: CommandStepPacket): int32 {.impl: "commandsteppacket_getId".} =
  79

proc getName(self: CommandStepPacket): string {.impl: "commandsteppacket_getName".} =
  "CommandStepPacket"
