import api

const pluginFile = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\PluginInterface2.cpp"

proc construct(self: RakNetPluginInterface2) {.impl: "raknetplugininterface2_construct".} =
  self.rakPeerInterface = nil
  self.tcpInterface = nil

proc destruct(self: RakNetPluginInterface2) {.impl: "raknetplugininterface2_destruct".} =
  discard

proc sendUnified(self: RakNetPluginInterface2, a0: ptr RakBitStream, a1: PacketPriority, a2: PacketReliability, a3: char, a4: RakAddressOrGuid, a5: bool) {.impl: "raknetplugininterface2_sendUnified".} =
  if self.rakPeerInterface != nil:
    discard self.rakPeerInterface.send(a0, a1, a2, a3, a4, a5, 0)
  elif self.tcpInterface != nil:
    self.tcpInterface.send(cast[cstring](a0.data), (a0.numberOfBitsUsed + 7) shr 3, a4.systemAddress, a5)
  elif not a5 and a4.rakNetGuid == RakNetPluginInterface2.unassignedRakNetGuid:
    var packet: RakPacket
    construct(packet.systemAddress)
    construct(packet.guid)
    packet.bitSize = a0.numberOfBitsUsed
    packet.data = a0.data
    packet.deleteData = false
    packet.guid = RakNetPluginInterface2.unassignedRakNetGuid
    packet.length = (a0.numberOfBitsUsed + 7) shr 3
    packet.systemAddress.assign(RakNetPluginInterface2.unassignedSystemAddress)
    packet.wasGeneratedLocally = false
    discard self.onReceive(addr packet)
    self.update()

proc getMyGUIDUnified(self: RakNetPluginInterface2): RakNetGuid {.impl: "raknetplugininterface2_getMyGUIDUnified".} =
  if self.rakPeerInterface != nil:
    return self.rakPeerInterface.getMyGUID()
  RakNetPluginInterface2.unassignedRakNetGuid

proc sendUnified(self: RakNetPluginInterface2, a0: cstring, a1: int32, a2: PacketPriority, a3: PacketReliability, a4: char, a5: RakAddressOrGuid, a6: bool) {.impl: "raknetplugininterface2_sendUnifiedV2".} =
  if self.rakPeerInterface != nil:
    discard self.rakPeerInterface.send(a0, a1, a2, a3, a4, a5, a6, 0)
  elif self.tcpInterface != nil:
    self.tcpInterface.send(a0, uint32(a1), a5.systemAddress, a6)
  elif not a6 and a5.rakNetGuid == RakNetPluginInterface2.unassignedRakNetGuid:
    var packet: RakPacket
    construct(packet.systemAddress)
    construct(packet.guid)
    packet.bitSize = uint32(a1) * 8
    packet.data = cast[ptr UncheckedArray[uint8]](a0)
    packet.deleteData = false
    packet.guid = RakNetPluginInterface2.unassignedRakNetGuid
    packet.length = uint32(a1)
    packet.systemAddress.assign(RakNetPluginInterface2.unassignedSystemAddress)
    packet.wasGeneratedLocally = false
    discard self.onReceive(addr packet)
    self.update()

proc allocatePacketUnified(self: RakNetPluginInterface2, a0: uint32): ptr RakPacket {.impl: "raknetplugininterface2_allocatePacketUnified".} =
  if self.rakPeerInterface != nil:
    return self.rakPeerInterface.allocatePacket(a0)
  if self.tcpInterface != nil:
    return cast[ptr RakPacket](self.tcpInterface.allocatePacket(a0))
  let packet = createShared(RakPacket)
  construct(packet.systemAddress)
  construct(packet.guid)
  packet.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(a0, pluginFile, 0x70))
  packet.bitSize = a0 shl 3
  packet.deleteData = true
  packet.guid = RakNetPluginInterface2.unassignedRakNetGuid
  packet.systemAddress.assign(RakNetPluginInterface2.unassignedSystemAddress)
  packet.wasGeneratedLocally = false
  packet

proc pushBackPacketUnified(self: RakNetPluginInterface2, a0: ptr RakPacket, a1: bool) {.impl: "raknetplugininterface2_pushBackPacketUnified".} =
  if self.rakPeerInterface != nil:
    self.rakPeerInterface.pushBackPacket(a0, a1)
  elif self.tcpInterface != nil:
    self.tcpInterface.pushBackPacket(a0, a1)
  else:
    discard self.onReceive(a0)
    self.update()

proc deallocPacketUnified(self: RakNetPluginInterface2, a0: ptr RakPacket) {.impl: "raknetplugininterface2_deallocPacketUnified".} =
  if self.rakPeerInterface != nil:
    self.rakPeerInterface.deallocatePacket(a0)
  elif self.tcpInterface != nil:
    self.tcpInterface.deallocatePacket(a0)
  else:
    rakFreeEx(a0.data, pluginFile, 0x99)
    if a0 != nil:
      deallocShared(a0)

proc sendListUnified(self: RakNetPluginInterface2, a0: ptr UncheckedArray[cstring], a1: ptr UncheckedArray[int32], a2: int32, a3: PacketPriority, a4: PacketReliability, a5: char, a6: RakAddressOrGuid, a7: bool): bool {.impl: "raknetplugininterface2_sendListUnified".} =
  if self.rakPeerInterface != nil:
    return self.rakPeerInterface.sendList(a0, a1, a2, a3, a4, a5, a6, a7, 0) != 0
  if self.tcpInterface != nil:
    return self.tcpInterface.sendList(a0, cast[ptr uint32](a1), a2, a6.systemAddress, a7) != 0
  if a7:
    return false
  if not (a6.rakNetGuid == RakNetPluginInterface2.unassignedRakNetGuid):
    return false
  var totalLength: uint32 = 0
  for i in 0 ..< a2:
    if a1[i] > 0:
      totalLength += uint32(a1[i])
  if totalLength == 0:
    return false
  let dataAggregate = rakMallocEx(totalLength, pluginFile, 0xb8)
  if dataAggregate == nil:
    (RakNet.notifyOutOfMemory)(pluginFile, 0xbb)
    return false
  var lengthOffset: uint32 = 0
  for i in 0 ..< a2:
    if a1[i] > 0:
      copyMem(cast[pointer](cast[uint](dataAggregate) + uint(lengthOffset)), a0[i], a1[i])
      lengthOffset += uint32(a1[i])
  self.sendUnified(cast[cstring](dataAggregate), int32(totalLength), a3, a4, a5, a6, false)
  rakFreeEx(dataAggregate, pluginFile, 200)
  true

proc setRakPeerInterface(self: RakNetPluginInterface2, a0: RakNetRakPeerInterface) {.impl: "raknetplugininterface2_setRakPeerInterface".} =
  self.rakPeerInterface = a0

proc setTCPInterface(self: RakNetPluginInterface2, a0: RakNetTCPInterface) {.impl: "raknetplugininterface2_setTCPInterface".} =
  self.tcpInterface = a0

proc onAttach(self: RakNetPluginInterface2) {.impl: "raknetplugininterface2_onAttach".} =
  discard

proc onDetach(self: RakNetPluginInterface2) {.impl: "raknetplugininterface2_onDetach".} =
  discard

proc update(self: RakNetPluginInterface2) {.impl: "raknetplugininterface2_update".} =
  discard

proc onReceive(self: RakNetPluginInterface2, a0: ptr RakPacket): int32 {.impl: "raknetplugininterface2_onReceive".} =
  1

proc onRakPeerStartup(self: RakNetPluginInterface2) {.impl: "raknetplugininterface2_onRakPeerStartup".} =
  discard

proc onRakPeerShutdown(self: RakNetPluginInterface2) {.impl: "raknetplugininterface2_onRakPeerShutdown".} =
  discard

proc onClosedConnection(self: RakNetPluginInterface2, a0: RakSystemAddress, a1: RakNetGuid, a2: RakNetPI2_LostConnectionReason) {.impl: "raknetplugininterface2_onClosedConnection".} =
  discard

proc onNewConnection(self: RakNetPluginInterface2, a0: RakSystemAddress, a1: RakNetGuid, a2: bool) {.impl: "raknetplugininterface2_onNewConnection".} =
  discard

proc onFailedConnectionAttempt(self: RakNetPluginInterface2, a0: ptr RakPacket, a1: RakNetPI2_FailedConnectionAttemptReason) {.impl: "raknetplugininterface2_onFailedConnectionAttempt".} =
  discard

proc usesReliabilityLayer(self: RakNetPluginInterface2): bool {.impl: "raknetplugininterface2_usesReliabilityLayer".} =
  false

proc onDirectSocketSend(self: RakNetPluginInterface2, a0: cstring, a1: uint32, a2: RakSystemAddress) {.impl: "raknetplugininterface2_onDirectSocketSend".} =
  discard

proc onDirectSocketReceive(self: RakNetPluginInterface2, a0: cstring, a1: uint32, a2: RakSystemAddress) {.impl: "raknetplugininterface2_onDirectSocketReceive".} =
  discard

proc onReliabilityLayerNotification(self: RakNetPluginInterface2, a0: cstring, a1: uint32, a2: RakSystemAddress, a3: bool) {.impl: "raknetplugininterface2_onReliabilityLayerNotification".} =
  discard

proc onInternalPacket(self: RakNetPluginInterface2, a0: ptr RakNetInternalPacket, a1: uint32, a2: RakSystemAddress, a3: uint32, a4: int32) {.impl: "raknetplugininterface2_onInternalPacket".} =
  discard

proc onAck(self: RakNetPluginInterface2, a0: uint32, a1: RakSystemAddress, a2: uint32) {.impl: "raknetplugininterface2_onAck".} =
  discard

proc onPushBackPacket(self: RakNetPluginInterface2, a0: cstring, a1: uint32, a2: RakSystemAddress) {.impl: "raknetplugininterface2_onPushBackPacket".} =
  discard
