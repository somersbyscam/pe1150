import api, serialize

proc destruct(self: SetEntityLinkPacket) {.impl: "setentitylinkpacket_destruct".} =
  discard

proc getId(self: SetEntityLinkPacket): int32 {.impl: "setentitylinkpacket_getId".} =
  41

proc getName(self: SetEntityLinkPacket): string {.impl: "setentitylinkpacket_getName".} =
  "SetEntityLinkPacket"

proc write(self: SetEntityLinkPacket, stream: BinaryStream) {.impl: "setentitylinkpacket_write".} =
  stream.writeEntityLink(self.link)

proc read(self: SetEntityLinkPacket, stream: BinaryStream) {.impl: "setentitylinkpacket_read".} =
  self.link = stream.getEntityLink()

proc handle(self: SetEntityLinkPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "setentitylinkpacket_handle".} =
  callback.handle(source, self)
