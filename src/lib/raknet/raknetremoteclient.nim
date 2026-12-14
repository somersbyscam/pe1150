import api

const rcHeader = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet/TCPInterface.h"
const rcSource = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\TCPInterface.cpp"

proc setActive(self: var RakNetRemoteClient, a0: bool) {.impl: "raknetremoteclient_setActive".} =
  if self.isActive != a0:
    self.isActive = a0
    lock(self.outgoingDataMutex)
    clear(self.outgoingData, rcHeader, 0xfb)
    unlock(self.outgoingDataMutex)
    if not self.isActive and self.socket != 0:
      discard libcClose(self.socket)
      self.socket = 0

proc sendOrBuffer(self: var RakNetRemoteClient, a0: ptr UncheckedArray[cstring], a1: ptr UncheckedArray[uint32], a2: int32) {.impl: "raknetremoteclient_sendOrBuffer".} =
  if self.isActive and a2 > 0:
    for i in 0 ..< int(a2):
      lock(self.outgoingDataMutex)
      discard writeBytes(self.outgoingData, a0[i], a1[i], rcSource, 0x532)
      unlock(self.outgoingDataMutex)

proc recv(self: var RakNetRemoteClient, a0: ptr char, a1: int32): int32 {.impl: "raknetremoteclient_recv".} =
  libcRecv(self.socket, a0, uint32(a1), 0)

proc send(self: var RakNetRemoteClient, a0: cstring, a1: uint32) {.impl: "raknetremoteclient_send".} =
  discard libcSend(self.socket, a0, a1, 0)
