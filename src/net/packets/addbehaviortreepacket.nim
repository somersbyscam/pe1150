import api

proc write(self: AddBehaviorTreePacket, stream: BinaryStream) {.impl: "addbehaviortreepacket_write".} =
  stream.writeString(self.tree)

proc read(self: AddBehaviorTreePacket, stream: BinaryStream) {.impl: "addbehaviortreepacket_read".} =
  self.tree = stream.getString()

proc handle(self: AddBehaviorTreePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "addbehaviortreepacket_handle".} =
  callback.handle(source, self)

proc destruct(self: AddBehaviorTreePacket) {.impl: "addbehaviortreepacket_destruct".} =
  discard

proc getId(self: AddBehaviorTreePacket): int32 {.impl: "addbehaviortreepacket_getId".} =
  90

proc getName(self: AddBehaviorTreePacket): string {.impl: "addbehaviortreepacket_getName".} =
  "AddBehaviorTreePacket"
