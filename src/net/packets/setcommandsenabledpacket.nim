import api

proc destruct(self: SetCommandsEnabledPacket) {.impl: "setcommandsenabledpacket_destruct".} =
  discard

proc getId(self: SetCommandsEnabledPacket): int32 {.impl: "setcommandsenabledpacket_getId".} =
  59

proc getName(self: SetCommandsEnabledPacket): string {.impl: "setcommandsenabledpacket_getName".} =
  "SetCommandsEnabledPacket"

proc write(self: SetCommandsEnabledPacket, stream: BinaryStream) {.impl: "setcommandsenabledpacket_write".} =
  stream.writeBool(self.enabled)

proc read(self: SetCommandsEnabledPacket, stream: BinaryStream) {.impl: "setcommandsenabledpacket_read".} =
  self.enabled = stream.getBool()

proc handle(self: SetCommandsEnabledPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "setcommandsenabledpacket_handle".} =
  callback.handle(source, self)
