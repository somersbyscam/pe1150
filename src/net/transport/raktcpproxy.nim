import api

proc construct(self: RakTcpProxy) {.impl: "raktcpproxy_construct".} =
  self.tcp = nil
  let tcp = newRakNetTCPInterface()
  let old = self.tcp
  self.tcp = tcp
  if old != nil:
    old.destruct()

proc destruct(self: RakTcpProxy) {.impl: "raktcpproxy_destruct".} =
  if self.tcp != nil:
    self.tcp.destruct()
  self.tcp = nil

proc connect(self: RakTcpProxy, host: string, port: uint16): RakSystemAddress {.impl: "raktcpproxy_connect".} =
  if not self.tcp.wasStarted():
    discard self.tcp.start(0x421, 0, 1, -99999, 2, nil)
  self.tcp.connect(cstring(host), port, false, 2, nil)

proc close(self: RakTcpProxy, address: RakSystemAddress) {.impl: "raktcpproxy_close".} =
  if self.tcp != nil:
    self.tcp.closeConnection(address)

proc send(self: RakTcpProxy, data: cstring, size: uint32, address: RakSystemAddress) {.impl: "raktcpproxy_send".} =
  if self.tcp != nil:
    self.tcp.send(data, size, address, false)

proc packetsAvailable(self: RakTcpProxy): bool {.impl: "raktcpproxy_packetsAvailable".} =
  if self.tcp == nil:
    return false
  self.tcp.receiveHasPackets()

proc nextPacket(self: RakTcpProxy): ptr RakPacket {.impl: "raktcpproxy_nextPacket".} =
  if self.tcp == nil:
    return nil
  self.tcp.receive()

proc deallocatePacket(self: RakTcpProxy, packet: ptr RakPacket) {.impl: "raktcpproxy_deallocatePacket".} =
  if self.tcp != nil:
    self.tcp.deallocatePacket(packet)

proc nextCompletedConnectionAttempt(self: RakTcpProxy): RakSystemAddress {.impl: "raktcpproxy_nextCompletedConnectionAttempt".} =
  if self.tcp == nil:
    return rakUnassignedSystemAddress()
  self.tcp.hasCompletedConnectionAttempt()

proc nextFailedConnectionAttempt(self: RakTcpProxy): RakSystemAddress {.impl: "raktcpproxy_nextFailedConnectionAttempt".} =
  if self.tcp == nil:
    return rakUnassignedSystemAddress()
  self.tcp.hasFailedConnectionAttempt()

proc nextLostConnection(self: RakTcpProxy): RakSystemAddress {.impl: "raktcpproxy_nextLostConnection".} =
  if self.tcp == nil:
    return rakUnassignedSystemAddress()
  self.tcp.hasLostConnection()
