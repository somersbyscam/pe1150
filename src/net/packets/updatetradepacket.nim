import api, serialize

proc destruct(self: UpdateTradePacket) {.impl: "updatetradepacket_destruct".} =
  discard

proc getId(self: UpdateTradePacket): int32 {.impl: "updatetradepacket_getId".} =
  81

proc getName(self: UpdateTradePacket): string {.impl: "updatetradepacket_getName".} =
  ""

proc write(self: UpdateTradePacket, stream: BinaryStream) {.impl: "updatetradepacket_write".} =
  stream.writeByte(self.containerId)
  stream.writeByte(self.containerType)
  stream.writeVarInt(self.unk14)
  stream.writeVarInt(self.unk18)
  stream.writeBool(self.unk1c)
  stream.writeUniqueId(self.entityId)
  stream.writeUniqueId(self.playerId)
  stream.writeString(self.displayName)
  let output = BinaryDataOutput(stream: stream)
  Tag.writeNamedTag(self.data.getName(), self.data, output)

proc read(self: UpdateTradePacket, stream: BinaryStream) {.impl: "updatetradepacket_read".} =
  self.containerId = stream.getByte()
  self.containerType = stream.getByte()
  self.unk14 = stream.getVarInt()
  self.unk18 = stream.getVarInt()
  self.unk1c = stream.getBool()
  self.entityId = stream.getUniqueId()
  self.playerId = stream.getUniqueId()
  self.displayName = stream.getString()
  let input = BinaryDataInput(stream: stream)
  let tag = NbtIo.read(input)
  discard self.data.assign(tag)

proc handle(self: UpdateTradePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "updatetradepacket_handle".} =
  callback.handle(source, self)
