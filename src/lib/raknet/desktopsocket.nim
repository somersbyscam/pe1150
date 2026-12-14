import api

proc fillHints(hints: pointer) =
  let h = cast[ptr UncheckedArray[uint32]](hints)
  h[1] = 0
  h[0] = 0
  h[3] = 0
  h[2] = 0
  h[6] = 0
  h[4] = 0
  h[7] = 0
  h[5] = 0
  h[2] = 2
  h[0] = 1

proc prepareAddrInfoHints2(T: typedesc[RakNet], a0: pointer) {.impl: "raknetraknetsocket2windowslinux_prepareAddrInfoHints2".} =
  fillHints(a0)

proc getMyIP_Windows_Linux_IPV4And6(T: typedesc[RakNet], a0: ptr RakSystemAddress) {.impl: "raknetraknetsocket2windowslinux_getMyIPWindowsLinuxIPV4And6".} =
  let list = cast[ptr UncheckedArray[RakSystemAddress]](a0)
  var host = ""
  discard libcGethostname(host)
  var entries: seq[LibcAddrInfo]
  var count = 0
  if libcGetaddrinfoHints(cstring(host), cstring(""), 1, 0, 2, 0, entries) == 0:
    for found in entries:
      if found.family == 10:
        for i in 0 ..< 28:
          list[count].address[i] = found.address[i]
      elif found.family == 2:
        for i in 0 ..< 16:
          list[count].address[i] = found.address[i]
      inc count
      if 0x13 < count:
        break
    if 0x13 < count:
      return
  var unassigned: RakSystemAddress
  construct(unassigned)
  for k in count ..< 0x14:
    assign(list[k], unassigned)

proc getMyIP_Windows_Linux(T: typedesc[RakNet], a0: ptr RakSystemAddress) {.impl: "raknetraknetsocket2windowslinux_getMyIPWindowsLinux".} =
  RakNet.getMyIP_Windows_Linux_IPV4And6(a0)

proc getMyAdapters_Windows_Linux(T: typedesc[RakNet], a0: ptr RakNetNetworkAdapter) {.impl: "raknetraknetsocket2windowslinux_getMyAdaptersWindowsLinux".} =
  RakNetSocketLayer.getMyAdapters(a0)
