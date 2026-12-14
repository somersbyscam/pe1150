import api

proc isPortInUse(T: typedesc[RakNetIRNS2_Berkley], a0: uint16, a1: cstring, a2: uint16, a3: int32): bool {.impl: "raknetirns2berkley_isPortInUse".} =
  let probe = RakNetRNS2_Linux()
  construct(RakNetRNS2_Berkley(probe))
  probe.socketType = RakNetRNS2Type(8)
  var params: RakNetRNS2_BerkleyBindParameters
  params.port = a0
  params.hostAddress = a1
  params.addressFamily = a2
  params.kind = a3

  var res = bindSharedIPV4And6(RakNetRNS2_Berkley(probe), addr params, cast[cstring](nil), 0)
  if res == 0:
    res = bindSendTest(RakNetRNS2_Berkley(probe), addr params, "", 0)
  probe.destruct()
  res == 2
