import api

proc construct(self: BatchedNetworkPeer, peer: NetworkPeer) {.impl: "batchednetworkpeer_construct".} =
  self.peer = peer
  self.stream = newBinaryStream()
  self.readStream = nil

proc destruct(self: BatchedNetworkPeer) {.impl: "batchednetworkpeer_destruct".} =
  discard

proc flush(self: BatchedNetworkPeer) {.impl: "batchednetworkpeer_flush".} =
  let data = self.stream.getAndReleaseData()
  if data.len != 0:
    self.peer.sendPacket(data, NetworkPeerReliability(1), 0)

proc sendPacket(self: BatchedNetworkPeer, data: string, reliability: NetworkPeerReliability, a2: int32) {.impl: "batchednetworkpeer_sendPacket".} =
  self.stream.writeString(data)

proc receivePacket(self: BatchedNetworkPeer, data: var string): int32 {.impl: "batchednetworkpeer_receivePacket".} =
  if self.readStream.isNil:
    var packet = ""
    let status = self.peer.receivePacket(packet)
    if status == 2:
      return 2
    if status == 0:
      self.readStream = newReadOnlyBinaryStream(packet)
    if self.readStream.isNil:
      return 1
  if self.readStream.readPos == uint32(self.readStream.buffer[].len):
    self.readStream = nil
    return 1
  data = self.readStream.getString()
  if self.readStream.readPos == uint32(self.readStream.buffer[].len):
    self.readStream = nil
  return 0

proc getNetworkStatus(self: BatchedNetworkPeer): NetworkPeerNetworkStatus {.impl: "batchednetworkpeer_getNetworkStatus".} =
  self.peer.getNetworkStatus()
