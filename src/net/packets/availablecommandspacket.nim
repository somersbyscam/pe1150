import api

proc write(self: AvailableCommandsPacket, stream: BinaryStream) {.impl: "availablecommandspacket_write".} =
  stream.writeString(self.commands)
  stream.writeString(self.unk10)

proc read(self: AvailableCommandsPacket, stream: BinaryStream) {.impl: "availablecommandspacket_read".} =
  self.commands = stream.getString()
  self.unk10 = stream.getString()

proc handle(self: AvailableCommandsPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "availablecommandspacket_handle".} =
  callback.handle(source, self)

proc destruct(self: AvailableCommandsPacket) {.impl: "availablecommandspacket_destruct".} =
  discard

proc getId(self: AvailableCommandsPacket): int32 {.impl: "availablecommandspacket_getId".} =
  78

proc getName(self: AvailableCommandsPacket): string {.impl: "availablecommandspacket_getName".} =
  "AvailableCommandsPacket"
