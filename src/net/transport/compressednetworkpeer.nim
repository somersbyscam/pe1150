import api

proc construct(self: CompressedNetworkPeer, peer: NetworkPeer) {.impl: "compressednetworkpeer_construct".} =
  self.peer = peer

proc destruct(self: CompressedNetworkPeer) {.impl: "compressednetworkpeer_destruct".} =
  discard

proc sendPacket(self: CompressedNetworkPeer, data: string, reliability: NetworkPeerReliability, a2: int32) {.impl: "compressednetworkpeer_sendPacket".} =
  let packet = Util.compress(data)
  self.traffic.sentRaw += data.len
  self.traffic.sent += packet.len
  self.peer.sendPacket(packet, reliability, a2)

proc receivePacket(self: CompressedNetworkPeer, data: var string): int32 {.impl: "compressednetworkpeer_receivePacket".} =
  var packet = ""
  result = self.peer.receivePacket(packet)
  if result == 0:
    var ok = false
    let plain = Util.decompress(packet, ok)
    result = 2
    if ok:
      result = 0
      self.traffic.received += packet.len
      self.traffic.receivedRaw += plain.len
      data = plain

proc getNetworkStatus(self: CompressedNetworkPeer): NetworkPeerNetworkStatus {.impl: "compressednetworkpeer_getNetworkStatus".} =
  self.peer.getNetworkStatus()
