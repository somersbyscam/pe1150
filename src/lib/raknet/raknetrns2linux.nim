import api

proc getMyIP(T: typedesc[RakNetRNS2_Linux], a0: ptr RakSystemAddress) {.impl: "raknetrns2linux_getMyIP".} =
  RakNet.getMyIP_Windows_Linux_IPV4And6(a0)

proc getMyAdapters(self: RakNetRNS2_Linux, a0: ptr RakNetNetworkAdapter) {.impl: "raknetrns2linux_getMyAdapters".} =
  RakNetSocketLayer.getMyAdapters(a0)

proc `bind`(self: RakNetRNS2_Linux, a0: ptr RakNetRNS2_BerkleyBindParameters, a1: cstring, a2: uint32): int32 {.impl: "raknetrns2linux_bind".} =
  let res = bindSharedIPV4And6(RakNetRNS2_Berkley(self), a0, a1, a2)
  if res != 0:
    return res
  bindSendTest(RakNetRNS2_Berkley(self), a0, a1, a2)

proc send(self: RakNetRNS2_Linux, a0: ptr RakNetRNS2_SendParameters, a1: cstring, a2: uint32): int32 {.impl: "raknetrns2linux_send".} =
  RakNetRNS2_Windows_Linux_360.send_Windows_Linux_360NoVDP(self.rns2Socket, a0, a1, a2)

proc destruct(self: RakNetRNS2_Linux) {.impl: "raknetrns2linux_destruct".} =
  if self.rns2Socket != -1:
    discard libcClose(self.rns2Socket)
  destruct(self.isRecvFromLoopThreadActive.lock)
