import api

template asCharPointer(p: untyped): untyped = cast[ptr UncheckedArray[char]](p)

proc cLen(p: ptr UncheckedArray[char]): int =
  while p[result] != '\0':
    inc result

proc cPut(dst: ptr UncheckedArray[char], s: string) =
  for i in 0 ..< s.len:
    dst[i] = s[i]
  dst[s.len] = '\0'

proc cCat(dst: ptr UncheckedArray[char], s: string) =
  let at = cLen(dst)
  for i in 0 ..< s.len:
    dst[at + i] = s[i]
  dst[at + s.len] = '\0'

proc cEq(a: ptr UncheckedArray[char], b: cstring): bool =
  let q = asCharPointer(b)
  var i = 0
  while true:
    if a[i] != q[i]:
      return false
    if a[i] == '\0':
      return true
    inc i

proc cAtoi(p: ptr UncheckedArray[char]): int32 =
  var i = 0
  while p[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  var negative = false
  if p[i] == '-':
    negative = true
    inc i
  elif p[i] == '+':
    inc i
  var value = 0'i64
  while p[i] in {'0' .. '9'}:
    value = value * 10 + int64(ord(p[i]) - ord('0'))
    if value > 0x80000000'i64:
      value = 0x80000000'i64
    inc i
  if negative:
    value = -value
  elif value > 0x7fffffff'i64:
    value = 0x7fffffff'i64
  int32(value)

proc isNameChar(c: char): bool =
  (uint8(c) + 0x99) < 0x14 or (uint8(c) + 0xbf) < 0x1a

proc isDigit(c: char): bool =
  c in {'0' .. '9'}

const unassignedText = "UNASSIGNED_SYSTEM_ADDRESS"

proc assignUnassigned(self: var RakSystemAddress) =
  for i in 0 ..< 128:
    self.address[i] = 0
  self.address[0] = 2

proc assign(self: var RakSystemAddress, a0: RakSystemAddress) {.impl: "raknetsystemaddress_assign".} =
  self.address = a0.address
  self.systemIndex = a0.systemIndex
  self.debugPort = a0.debugPort

proc toInteger(T: typedesc[RakSystemAddress], a0: RakSystemAddress): uint32 {.impl: "raknetsystemaddress_toInteger".} =
  let first = sfhIncremental(cast[ptr UncheckedArray[uint8]](unsafeAddr a0.address[2]), 2, 2)
  if rakAddrU16(a0, 0) == 2:
    sfhIncremental(cast[ptr UncheckedArray[uint8]](unsafeAddr a0.address[4]), 4, first)
  else:
    sfhIncremental(cast[ptr UncheckedArray[uint8]](unsafeAddr a0.address[8]), 0x10, first)

proc toString(self: RakSystemAddress, a0: bool, a1: char): ptr char {.impl: "raknetsystemaddress_toString".} =
  let at = RakSystemAddress.toStringIndex
  RakSystemAddress.toStringIndex = at + 1
  let buffer = cast[ptr char](addr RakSystemAddress.toStringBuffers[int(at and 7)][0])
  toString_New(self, a0, buffer, a1)
  buffer

proc toString(self: RakSystemAddress, a0: bool, a1: ptr char, a2: char) {.impl: "raknetsystemaddress_toStringV2".} =
  toString_New(self, a0, a1, a2)

proc equalsExcludingPort(self: RakSystemAddress, a0: RakSystemAddress): bool {.impl: "raknetsystemaddress_equalsExcludingPort".} =
  let family = rakAddrU16(self, 0)
  if family == 10:
    return rakAddr6Compare(self, a0) == 0
  if family == 2:
    return rakAddrU32(self, 4) == rakAddrU32(a0, 4)
  false

proc getPort(self: RakSystemAddress): uint16 {.impl: "raknetsystemaddress_getPort".} =
  rakSwap16(rakAddrU16(self, 2))

proc setPort(self: var RakSystemAddress, a0: uint16) {.impl: "raknetsystemaddress_setPort".} =
  rakAddrSetU16(self, 2, rakSwap16(a0))

proc getPortNetworkOrder(self: RakSystemAddress): uint16 {.impl: "raknetsystemaddress_getPortNetworkOrder".} =
  rakAddrU16(self, 2)

proc setPortHostOrder(self: var RakSystemAddress, a0: uint16) {.impl: "raknetsystemaddress_setPortHostOrder".} =
  rakAddrSetU16(self, 2, rakSwap16(a0))
  self.debugPort = a0

proc setPortNetworkOrder(self: var RakSystemAddress, a0: uint16) {.impl: "raknetsystemaddress_setPortNetworkOrder".} =
  rakAddrSetU16(self, 2, a0)
  self.debugPort = rakSwap16(a0)

proc sameAddress(a: RakSystemAddress, b: RakSystemAddress): bool =
  if rakAddrU16(a, 2) == rakAddrU16(b, 2):
    let family = rakAddrU16(a, 0)
    if family == 10:
      return rakAddr6Compare(a, b) == 0
    if family != 2:
      return false
    return rakAddrU32(a, 4) == rakAddrU32(b, 4)
  false

proc `==`(self: RakSystemAddress, a0: RakSystemAddress): bool {.impl: "raknetsystemaddress_operator".} =
  sameAddress(self, a0)

proc `!=`(self: RakSystemAddress, a0: RakSystemAddress): bool {.impl: "raknetsystemaddress_operatorV2".} =
  not sameAddress(self, a0)

proc `>`(self: RakSystemAddress, a0: RakSystemAddress): bool {.impl: "raknetsystemaddress_operatorV3".} =
  if rakAddrU16(self, 2) == rakAddrU16(a0, 2):
    if rakAddrU16(self, 0) != 2:
      return rakAddr6Compare(self, a0) > 0
    return rakAddrU32(a0, 4) < rakAddrU32(self, 4)
  rakAddrU16(a0, 2) < rakAddrU16(self, 2)

proc `<`(self: RakSystemAddress, a0: RakSystemAddress): bool {.impl: "raknetsystemaddress_operatorV4".} =
  if rakAddrU16(self, 2) == rakAddrU16(a0, 2):
    if rakAddrU16(self, 0) != 2:
      return rakAddr6Compare(self, a0) > 0
    return rakAddrU32(self, 4) < rakAddrU32(a0, 4)
  rakAddrU16(self, 2) < rakAddrU16(a0, 2)

proc size(T: typedesc[RakSystemAddress]): uint32 {.impl: "raknetsystemaddress_size".} =
  0x1d

proc getIPVersion(self: RakSystemAddress): uint8 {.impl: "raknetsystemaddress_getIPVersion".} =
  if rakAddrU16(self, 0) != 2: 6 else: 4

proc getIPPROTO(self: RakSystemAddress): int32 {.impl: "raknetsystemaddress_getIPPROTO".} =
  if rakAddrU16(self, 0) != 2: 0x29 else: 0

proc setToLoopback(self: var RakSystemAddress) {.impl: "raknetsystemaddress_setToLoopback".} =
  let notV4 = rakAddrU16(self, 0) != 2
  let text = if notV4: RakNet.IPV6_LOOPBACK else: RakNet.IPV4_LOOPBACK
  discard fromString(self, text, '\0', if notV4: 6 else: 4)

proc setToLoopback(self: var RakSystemAddress, a0: uint8) {.impl: "raknetsystemaddress_setToLoopbackV2".} =
  let text = if a0 == 4: RakNet.IPV4_LOOPBACK else: RakNet.IPV6_LOOPBACK
  discard fromString(self, text, '\0', int32(a0))

proc fromString(self: var RakSystemAddress, a0: cstring, a1: char, a2: int32): bool {.impl: "raknetsystemaddress_fromString".} =
  if a0.isNil:
    for i in 0 ..< 128:
      self.address[i] = 0
    rakAddrSetU16(self, 0, 2)
    return true
  let str = asCharPointer(a0)
  if cLen(str) > 0xff:
    let log = RakNet.rakDebugLogCallback
    if not log.isNil:
      discard log("Hostname: %s\n", [fmtArg($a0)])
  var ip: array[0x120, char]
  var port: array[0x20, char]
  let ipp = cast[ptr UncheckedArray[char]](addr ip[0])
  let portp = cast[ptr UncheckedArray[char]](addr port[0])
  var idx = 0
  var loopback = false
  if a2 == 4:
    loopback = cEq(str, RakNet.IPV4_LOOPBACK)
  elif a2 == 6 and cEq(str, RakNet.IPV6_LOOPBACK):
    rakAddrSetU16(self, 0, 10)
    loopback = true
  if loopback:
    cPut(ipp, $(if a2 == 4: RakNet.IPV4_LOOPBACK else: RakNet.IPV6_LOOPBACK))
  else:
    var isName = false
    var k = 0
    while str[k] != '\0':
      if isNameChar(str[k]):
        isName = true
        break
      inc k
    if isName:
      for i in 0 ..< 0x100:
        ip[i] = str[i]
        if str[i] == '\0':

          for j in i + 1 ..< 0x100:
            ip[j] = '\0'
          break
      ip[0xff] = '\0'
      idx = 0
    else:
      var c = str[0]
      if c != '\0' and c != a1:
        var pos = 0
        while true:
          idx = pos
          let allowed = isDigit(c) or c in {'-', '.', '/', ':', 'A' .. 'F', 'a' .. 'f', '%'}
          if not allowed:
            break
          ip[idx] = c
          if idx + 1 < 0x100:
            c = str[idx + 1]
            if c != '\0' and c != a1:
              pos = idx + 1
              continue
          idx = idx + 1
          break
      ip[idx] = '\0'
  var portLen = 0
  if a1 != '\0' and str[idx] == a1:
    while true:
      if str[portLen + idx + 1] == '\0':
        break
      port[portLen] = str[portLen + idx + 1]
      inc portLen
      if not (portLen < 0x20):
        break

  if portLen < 0x20:
    port[portLen] = '\0'
  else:
    ip[0] = '\0'
  WSAStartupSingleton.AddRef()
  var entries: seq[LibcAddrInfo]
  let family = if a2 == 6: 10'i32 elif a2 == 4: 2'i32 else: 0'i32
  discard libcGetaddrinfoHints(cast[cstring](addr ip[0]), nil, 0, family, 2, 0, entries)
  if entries.len == 0:
    if a2 != 6:
      return false
    discard libcGetaddrinfoHints(cast[cstring](addr ip[0]), nil, 0, 0, 2, 0, entries)
    if entries.len == 0:
      return false
  let oldPort = rakAddrU16(self, 2)
  let found = entries[0]
  let count = if found.family == 2: 16 else: 28
  for i in 0 ..< count:
    self.address[i] = found.address[i]
  WSAStartupSingleton.Deref()
  if port[0] == '\0':
    rakAddrSetU16(self, 2, oldPort)
  else:
    let value = uint16(cAtoi(portp))
    rakAddrSetU16(self, 2, rakSwap16(value))
    self.debugPort = value
  true

proc isLoopback(self: RakSystemAddress): bool {.impl: "raknetsystemaddress_isLoopback".} =
  if rakAddrU16(self, 0) == 2:
    let a = rakAddrU32(self, 4)
    return a == 0 or a == 0x0100007f'u32

  for i in 8 ..< 23:
    if self.address[i] != 0:
      return false
  self.address[23] == 1

proc toString_Old(self: RakSystemAddress, a0: bool, a1: ptr char, a2: char) {.impl: "raknetsystemaddress_toStringOld".} =
  let dst = asCharPointer(a1)
  if rakAddrU16(self, 2) == 0:
    var zero = false
    if rakAddrU16(self, 0) == 10:
      zero = true
      for i in 8 ..< 24:
        if self.address[i] != 0:
          zero = false
          break
    elif rakAddrU16(self, 0) == 2:
      zero = rakAddrU32(self, 4) == 0
    else:
      zero = false
    if zero:
      cPut(dst, unassignedText)
      return

  cPut(dst, $self.address[4] & "." & $self.address[5] & "." & $self.address[6] & "." & $self.address[7])
  if a0:
    cCat(dst, $a2)
    let port = rakSwap16(rakAddrU16(self, 2))
    cCat(dst, $int32(port))

proc toString_New(self: RakSystemAddress, a0: bool, a1: ptr char, a2: char) {.impl: "raknetsystemaddress_toStringNew".} =
  let dst = asCharPointer(a1)
  let family = rakAddrU16(self, 0)
  var viaV6 = false
  if rakAddrU16(self, 2) == 0:
    if family == 10:
      var zero = true
      for i in 8 ..< 24:
        if self.address[i] != 0:
          zero = false
          break
      if zero:
        cPut(dst, unassignedText)
        return
      viaV6 = true
    elif family != 2:
      viaV6 = true
    elif rakAddrU32(self, 4) == 0:
      cPut(dst, unassignedText)
      return
  elif family != 2:
    viaV6 = true
  var host = ""
  let status = libcGetnameinfo(unsafeAddr self.address[0], if viaV6: 0x1c else: 0x10, if viaV6: 0x2e else: 0x16, 2, host)
  if status != 0:
    dst[0] = '\0'
  else:
    cPut(dst, host)
  if a0:
    cCat(dst, $a2)
    let port = rakSwap16(rakAddrU16(self, 2))
    cCat(dst, $int32(port))

proc construct(self: var RakSystemAddress) {.impl: "raknetsystemaddress_construct".} =
  for i in 0 ..< 128:
    self.address[i] = 0
  rakAddrSetU16(self, 0, 2)
  self.systemIndex = 0xffff
  self.debugPort = 0

proc construct(self: var RakSystemAddress, a0: cstring) {.impl: "raknetsystemaddress_constructV2".} =
  rakAddrSetU32(self, 0, 2)
  self.debugPort = 0
  discard fromString(self, a0, '|', 0)
  self.systemIndex = 0xffff

proc construct(self: var RakSystemAddress, a0: cstring, a1: uint16) {.impl: "raknetsystemaddress_constructV3".} =
  var port = a1
  rakAddrSetU16(self, 0, 2)
  if not fromString(self, a0, '\0', 0):
    assignUnassigned(self)
    self.systemIndex = 0xffff
    port = 0
  else:
    rakAddrSetU16(self, 2, rakSwap16(port))
  self.debugPort = port
  self.systemIndex = 0xffff

proc fromStringExplicitPort(self: var RakSystemAddress, a0: cstring, a1: uint16, a2: int32): bool {.impl: "raknetsystemaddress_fromStringExplicitPort".} =
  var port = a1
  var ok = true
  if not fromString(self, a0, '\0', a2):
    assignUnassigned(self)
    self.systemIndex = 0xffff
    port = 0
    ok = false
  else:
    rakAddrSetU16(self, 2, rakSwap16(port))
  self.debugPort = port
  ok

proc fixForIPVersion(self: var RakSystemAddress, a0: RakSystemAddress) {.impl: "raknetsystemaddress_fixForIPVersion".} =
  let family = rakAddrU16(self, 0)
  var text = ""
  var viaV6 = false
  var unassigned = false
  if rakAddrU16(self, 2) == 0:
    if family != 10:
      if family == 2:
        if rakAddrU32(self, 4) == 0:
          unassigned = true

      else:
        viaV6 = true
    else:
      unassigned = true
      for i in 8 ..< 24:
        if self.address[i] != 0:
          unassigned = false
          break
      viaV6 = not unassigned
  elif family != 2:
    viaV6 = true
  if unassigned:
    text = unassignedText
  else:
    let status = libcGetnameinfo(addr self.address[0], if viaV6: 0x1c else: 0x10, if viaV6: 0x2e else: 0x16, 2, text)
    if status != 0:
      text = ""
  if text == $RakNet.IPV6_LOOPBACK:
    if rakAddrU16(a0, 0) == 2:
      discard fromString(self, RakNet.IPV4_LOOPBACK, '\0', 4)
  elif text == $RakNet.IPV4_LOOPBACK and rakAddrU16(a0, 0) != 2:
    discard fromString(self, RakNet.IPV6_LOOPBACK, '\0', 6)

proc isValidIPAddress(self: var RakSystemAddress): bool {.impl: "raknetsystemaddress_isValidIPAddress".} =
  if rakAddrU16(self, 0) == 2:
    return self.address[4] != 0
  true

proc isLANAddress(self: var RakSystemAddress): bool {.impl: "raknetsystemaddress_isLANAddress".} =
  let top = rakAddrU32(self, 4) shr 24
  top == 0xc0 or top == 10

proc isLinkLocalAddress(self: var RakSystemAddress): bool {.impl: "raknetsystemaddress_isLinkLocalAddress".} =
  if rakAddrU16(self, 0) == 2:
    return rakAddrU16(self, 4) == 0xfea9
  self.address[8] == 0xfe and self.address[9] == 0x80 and self.address[10] == 0 and self.address[11] == 0 and
    self.address[12] == 0 and self.address[13] == 0 and self.address[14] == 0 and self.address[15] == 0

proc isMulticastAddress(self: var RakSystemAddress): bool {.impl: "raknetsystemaddress_isMulticastAddress".} =
  if rakAddrU16(self, 0) == 2:
    return (self.address[4] and 0xf0) == 0xe0
  self.address[8] == 0xff

proc setBinaryAddress(self: var RakSystemAddress, a0: cstring, a1: char): bool {.impl: "raknetsystemaddress_setBinaryAddress".} =
  let str = asCharPointer(a0)
  var ipb: array[75, char]
  var portb: array[10, char]
  var at = 0
  var cursor = 0
  if str[0] != '\0':
    var named = false
    var k = 0
    while str[k] != '\0':
      if isNameChar(str[k]):
        named = true
        break
      inc k
    if named:
      var same = true
      let lh = "localhost"
      for i in 0 ..< 9:
        let c = str[i]
        let lower = if c in {'A' .. 'Z'}: char(uint8(c) + 32) else: c
        if lower != lh[i]:
          same = false
          break
      if same:
        rakAddrSetU32(self, 4, libcInetAddr("127.0.0.1"))
        if str[9] != '\0':
          let value = uint16(cAtoi(cast[ptr UncheckedArray[char]](addr str[9])))
          rakAddrSetU16(self, 2, rakSwap16(value))
          self.debugPort = value
        return true
      ipb[0] = '\0'
      RakNetRakNetSocket2.domainNameToIP(a0, cast[ptr char](addr ipb[0]))
      if ipb[0] == '\0':
        assignUnassigned(self)
        self.debugPort = 0
        self.systemIndex = 0xffff
        return false
      rakAddrSetU32(self, 4, libcInetAddr($cast[cstring](addr ipb[0])))
      return true
    var c = str[0]
    while c != '\0':
      if at > 0x15 or c == a1:
        cursor = at
        break
      if c != '.' and not isDigit(c):
        cursor = at
        break
      ipb[at] = c
      cursor = at + 1
      c = str[at + 1]
      inc at
  ipb[at] = '\0'
  portb[0] = '\0'
  if str[cursor] != '\0' and str[at + 1] != '\0':
    var count = 0
    if at < 0x1f:
      for k in 0 ..< 10:
        let index = at + 1 + k
        if index >= 0x20:
          break
        let c = str[index]
        if not isDigit(c):
          break
        portb[k] = c
        count = k + 1

    if count < 10:
      portb[count] = '\0'
    else:
      ipb[0] = '\0'
  if ipb[0] != '\0':
    rakAddrSetU32(self, 4, libcInetAddr($cast[cstring](addr ipb[0])))
  if portb[0] != '\0':
    let value = uint16(cAtoi(cast[ptr UncheckedArray[char]](addr portb[0])))
    rakAddrSetU16(self, 2, rakSwap16(value))
    self.debugPort = value
  true

proc copyPort(self: var RakSystemAddress, a0: RakSystemAddress) {.impl: "raknetsystemaddress_copyPort".} =
  rakAddrSetU16(self, 2, rakAddrU16(a0, 2))
  self.debugPort = a0.debugPort
