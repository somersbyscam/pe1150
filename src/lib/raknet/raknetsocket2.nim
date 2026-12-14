import api

proc construct(self: RakNetRakNetSocket2) {.impl: "raknetraknetsocket2_construct".} =
  construct(self.boundAddress)
  self.eventHandler = nil

proc setRecvEventHandler(self: RakNetRakNetSocket2, a0: RakNetRNS2EventHandler) {.impl: "raknetraknetsocket2_setRecvEventHandler".} =
  self.eventHandler = a0

proc getSocketType(self: RakNetRakNetSocket2): RakNetRNS2Type {.impl: "raknetraknetsocket2_getSocketType".} =
  self.socketType

proc setSocketType(self: RakNetRakNetSocket2, a0: RakNetRNS2Type) {.impl: "raknetraknetsocket2_setSocketType".} =
  self.socketType = a0

proc isBerkleySocket(self: RakNetRakNetSocket2): bool {.impl: "raknetraknetsocket2_isBerkleySocket".} =
  int32(self.socketType) != 3 and int32(self.socketType) != 0

proc getBoundAddress(self: RakNetRakNetSocket2): RakSystemAddress {.impl: "raknetraknetsocket2_getBoundAddress".} =
  self.boundAddress

proc getMyIP(T: typedesc[RakNetRakNetSocket2], a0: ptr RakSystemAddress) {.impl: "raknetraknetsocket2_getMyIP".} =
  RakNet.getMyIP_Windows_Linux_IPV4And6(a0)

proc getMyAdapters(self: RakNetRakNetSocket2, a0: ptr RakNetNetworkAdapter) {.impl: "raknetraknetsocket2_getMyAdapters".} =
  RakNetSocketLayer.getMyAdapters(a0)

proc getUserConnectionSocketIndex(self: RakNetRakNetSocket2): uint32 {.impl: "raknetraknetsocket2_getUserConnectionSocketIndex".} =
  self.userConnectionSocketIndex

proc setUserConnectionSocketIndex(self: RakNetRakNetSocket2, a0: uint32) {.impl: "raknetraknetsocket2_setUserConnectionSocketIndex".} =
  self.userConnectionSocketIndex = a0

proc getEventHandler(self: RakNetRakNetSocket2): RakNetRNS2EventHandler {.impl: "raknetraknetsocket2_getEventHandler".} =
  self.eventHandler

proc domainNameToIP(T: typedesc[RakNetRakNetSocket2], a0: cstring, a1: ptr char) {.impl: "raknetraknetsocket2_domainNameToIP".} =
  RakNet.domainNameToIP_Berkley_IPV4And6(a0, a1)

proc setMulticastInterface(self: RakNetRakNetSocket2, a0: int32) {.impl: "raknetraknetsocket2_setMulticastInterface".} =
  discard

proc destruct(self: RakNetRakNetSocket2) {.impl: "raknetraknetsocket2_destruct".} =
  discard
