import api

proc prepareAddrInfoHints(T: typedesc[RakNet], a0: pointer) {.impl: "raknetsocketlayer_prepareAddrInfoHints".} =
  let h = cast[ptr UncheckedArray[uint32]](a0)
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

proc setSocketOptions(T: typedesc[RakNetSocketLayer], a0: int32, a1: bool, a2: bool) {.impl: "raknetsocketlayer_setSocketOptions".} =
  var word = 0x40000'u32
  discard libcSetsockopt(a0, 1, 8, addr word, 4)
  word = 0
  discard libcSetsockopt(a0, 1, 0xd, addr word, 4)
  word = 0x4000
  discard libcSetsockopt(a0, 1, 7, addr word, 4)
  if not a1:
    discard libcFcntl(a0, 4, 0x800)
  if a2:
    word = 1
    discard libcSetsockopt(a0, 1, 6, addr word, 4)

type
  SlIfReq = object
    name: array[16, char]
    family: uint16
    port: uint16
    address: uint32
    pad: array[8, uint8]
  SlIfConf = object
    len: int32
    buf: pointer

proc slInetNtoa(address: uint32): string =
  $(address and 0xff) & "." & $((address shr 8) and 0xff) & "." & $((address shr 16) and 0xff) & "." & $(address shr 24)

proc getSubNetForSocketAndIp(T: typedesc[RakNetSocketLayer], a0: RakNetRakString): RakNetRakString {.impl: "raknetsocketlayer_getSubNetForSocketAndIp".} =
  var found, mask: RakNetRakString
  construct(found)
  construct(mask)
  result.sharedString = nil
  let fd = libcSocket(2, 2, 0)
  var done = false
  if fd >= 0:
    var buffer: array[63, SlIfReq]
    var conf = SlIfConf(len: 1999, buf: addr buffer[0])
    if libcIoctl(fd, 0x8912'u32, addr conf) >= 0:
      let count = int(uint32(conf.len) shr 5)
      for i in 0 ..< count:
        let text = slInetNtoa(buffer[i].address)
        discard assign(found, cast[ptr char](cstring(text)))
        if a0 == found:
          let fd2 = libcSocket(2, 2, 0)
          if fd2 < 0:
            done = true
            break
          var req: SlIfReq
          req.family = 2
          for k in 0 ..< 0xf:
            req.name[k] = buffer[i].name[k]
            if buffer[i].name[k] == '\0':
              break
          discard libcIoctl(fd2, 0x891b'u32, addr req)
          discard libcClose(fd2)
          discard libcClose(fd)
          let maskText = slInetNtoa(req.address)
          discard assign(mask, cast[ptr char](cstring(maskText)))
          construct(result, mask)
          done = true
          break
      if not done:
        discard libcClose(fd)
  if not done or result.sharedString.isNil:
    construct(result)
  destruct(found)
  destruct(mask)
proc getMyAdapters(T: typedesc[RakNetSocketLayer], a0: ptr RakNetNetworkAdapter) {.impl: "raknetsocketlayer_getMyAdapters".} =
  discard

proc getMyIP_Win32(T: typedesc[RakNet], a0: ptr RakSystemAddress) {.impl: "raknetsocketlayer_getMyIPWin32".} =
  let list = cast[ptr UncheckedArray[RakSystemAddress]](a0)
  var host = ""
  if libcGethostname(host) == -1:
    return
  var entries: seq[LibcAddrInfo]
  var count = 0
  discard libcGetaddrinfoHints(cstring(host), cstring(""), 1, 0, 2, 0, entries)
  for found in entries:
    if found.family != 2:
      for i in 16 ..< 28:
        list[count].address[i] = found.address[i]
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

proc getMyIP(T: typedesc[RakNetSocketLayer], a0: ptr RakSystemAddress) {.impl: "raknetsocketlayer_getMyIP".} =
  RakNet.getMyIP_Win32(a0)

proc getLocalPort(T: typedesc[RakNetSocketLayer], a0: int32): uint16 {.impl: "raknetsocketlayer_getLocalPort".} =
  var local: RakSystemAddress
  construct(local)
  RakNetSocketLayer.getSystemAddress(a0, addr local)
  local.getPort()

proc getSystemAddress(T: typedesc[RakNetSocketLayer], a0: int32, a1: ptr RakSystemAddress) {.impl: "raknetsocketlayer_getSystemAddress".} =
  RakNetRNS2_Berkley.getSystemAddressIPV4And6(a0, a1)

proc getSystemAddress_Old(T: typedesc[RakNetSocketLayer], a0: int32, a1: ptr RakSystemAddress) {.impl: "raknetsocketlayer_getSystemAddressOld".} =
  var sa: array[16, uint8]
  var length = 0x10'u32
  if libcGetsockname(a0, addr sa[0], length) == 0:
    rakAddrSetU16(a1[], 2, uint16(sa[2]) or (uint16(sa[3]) shl 8))
    a1.debugPort = rakSwap16(rakAddrU16(a1[], 2))
    rakAddrSetU32(a1[], 4, uint32(sa[4]) or (uint32(sa[5]) shl 8) or (uint32(sa[6]) shl 16) or (uint32(sa[7]) shl 24))
  else:
    var unassigned: RakSystemAddress
    construct(unassigned)
    assign(a1[], unassigned)

proc getFirstBindableIP(T: typedesc[RakNetSocketLayer], a0: ptr char, a1: int32): bool {.impl: "raknetsocketlayer_getFirstBindableIP".} =
  var list: array[20, RakSystemAddress]
  for i in 0 ..< 20:
    construct(list[i])
  var unassigned: RakSystemAddress
  construct(unassigned)
  RakNet.getMyIP_Win32(addr list[0])
  var pick = 0
  if a1 != 0:
    var at = 0
    if a1 == 10:
      while at < 0x14:
        if list[at] == unassigned:
          break
        if list[at].getIPVersion() == 6:
          break
        inc at
    elif a1 == 2:
      while at < 0x14:
        if list[at] == unassigned:
          break
        if list[at].getIPVersion() == 4:
          break
        inc at
    else:
      while at < 0x14:
        if list[at] == unassigned:
          break
        inc at
    if at == 0x14:
      return false
    if list[at] == unassigned:
      return false
    pick = at
  list[pick].toString(false, a0, '|')
  true
