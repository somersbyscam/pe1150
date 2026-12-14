import api
import std/deques

proc destruct(self: LocalNetworkPeer) {.impl: "localnetworkpeer_destruct".} =
  if self.otherPeer != nil:
    self.otherPeer.otherPeer = nil
    self.otherPeer = nil

proc setOtherPeer(self: LocalNetworkPeer, other: LocalNetworkPeer) {.impl: "localnetworkpeer_setOtherPeer".} =
  self.otherPeer = other

proc sendPacket(self: LocalNetworkPeer, data: string, reliability: NetworkPeerReliability, a2: int32) {.impl: "localnetworkpeer_sendPacket".} =
  if self.otherPeer != nil:
    self.otherPeer.incoming.addLast data

proc addIncomingData(self: LocalNetworkPeer, data: string) {.impl: "localnetworkpeer_addIncomingData".} =
  self.incoming.addLast data

proc receivePacket(self: LocalNetworkPeer, data: var string): int32 {.impl: "localnetworkpeer_receivePacket".} =
  if self.incoming.len == 0:
    return 1
  data = self.incoming.popFirst()
  return 0

proc getNetworkStatus(self: LocalNetworkPeer): NetworkPeerNetworkStatus {.impl: "localnetworkpeer_getNetworkStatus".} =
  result.unk0 = 0
  result.unk8 = 0x05f5e10000000000'u64
  result.unk10 = 0
