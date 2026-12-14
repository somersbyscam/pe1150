import api

proc destruct(self: ClientToServerHandshakePacket) {.impl: "clienttoserverhandshakepacket_destruct".} =
  discard

proc getId(self: ClientToServerHandshakePacket): int32 {.impl: "clienttoserverhandshakepacket_getId".} =
  4

proc getName(self: ClientToServerHandshakePacket): string {.impl: "clienttoserverhandshakepacket_getName".} =
  "ClientToServerHandshakePacket"

proc write(self: ClientToServerHandshakePacket, stream: BinaryStream) {.impl: "clienttoserverhandshakepacket_write".} =
  discard

proc read(self: ClientToServerHandshakePacket, stream: BinaryStream) {.impl: "clienttoserverhandshakepacket_read".} =
  discard

proc handle(self: ClientToServerHandshakePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "clienttoserverhandshakepacket_handle".} =
  callback.handle(source, self)
