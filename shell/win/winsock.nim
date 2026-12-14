import api
import winbase, winthread, winfd, winfile

type
  Socket = uint
  WsaData = array[512, uint8]
  WinFdSet = object
    count: uint32
    sockets: array[64, Socket]
  WinTimeval = object
    sec, usec: int32
  AddrInfo = object
    flags, family, socktype, protocol: int32
    addrLen: uint
    canonName: cstring
    address: pointer
    next: ptr AddrInfo
  HostEnt = object
    name: cstring
    aliases: ptr cstring
    addrType: int16
    length: int16
    addrList: ptr UncheckedArray[ptr uint32]
  SocketAddress = object
    address: pointer
    length: int32
  UnicastAddress = object
    length: uint32
    flags: uint32
    next: ptr UnicastAddress
    address: SocketAddress
    prefixOrigin, suffixOrigin, dadState: int32
    validLifetime, preferredLifetime, leaseLifetime: uint32
    onLinkPrefixLength: uint8
  AdapterAddresses = object
    length: uint32
    ifIndex: uint32
    next: ptr AdapterAddresses
    adapterName: cstring
    firstUnicast: ptr UnicastAddress
    firstAnycast, firstMulticast, firstDns: pointer
    dnsSuffix, description, friendlyName: ptr uint16
    physicalAddress: array[8, uint8]
    physicalAddressLength: uint32
    flags: uint32
    mtu: uint32
    ifType: uint32
    operStatus: int32

const
  invalidSocket = high(uint)
  afInet6Linux = 10'u16
  afInet6Win = 23'u16

proc wsaStartup(version: uint16, data: var WsaData): int32 {.importc: "WSAStartup", stdcall.}
proc wsaGetLastError(): int32 {.importc: "WSAGetLastError", stdcall.}
proc wsocket(family, kind, protocol: int32): Socket {.importc: "socket", stdcall.}
proc wclosesocket(s: Socket): int32 {.importc: "closesocket", stdcall.}
proc wbind(s: Socket, address: pointer, length: int32): int32 {.importc: "bind", stdcall.}
proc wconnect(s: Socket, address: pointer, length: int32): int32 {.importc: "connect", stdcall.}
proc wlisten(s: Socket, backlog: int32): int32 {.importc: "listen", stdcall.}
proc waccept(s: Socket, address: pointer, length: ptr int32): Socket {.importc: "accept", stdcall.}
proc wshutdown(s: Socket, how: int32): int32 {.importc: "shutdown", stdcall.}
proc wsetsockopt(s: Socket, level, name: int32, value: pointer, length: int32): int32 {.importc: "setsockopt", stdcall.}
proc wgetsockopt(s: Socket, level, name: int32, value: pointer, length: ptr int32): int32 {.importc: "getsockopt", stdcall.}
proc wgetsockname(s: Socket, address: pointer, length: ptr int32): int32 {.importc: "getsockname", stdcall.}
proc wrecvfrom(s: Socket, buffer: pointer, length, flags: int32, address: pointer, addressLength: ptr int32): int32 {.importc: "recvfrom", stdcall.}
proc wsendto(s: Socket, buffer: pointer, length, flags: int32, address: pointer, addressLength: int32): int32 {.importc: "sendto", stdcall.}
proc wrecv(s: Socket, buffer: pointer, length, flags: int32): int32 {.importc: "recv", stdcall.}
proc wsend(s: Socket, buffer: pointer, length, flags: int32): int32 {.importc: "send", stdcall.}
proc wselect(nfds: int32, readSet, writeSet, exceptSet: ptr WinFdSet, timeout: ptr WinTimeval): int32 {.importc: "select", stdcall.}
proc wioctlsocket(s: Socket, command: int32, argument: ptr uint32): int32 {.importc: "ioctlsocket", stdcall.}
proc wsaIoctl(s: Socket, code: uint32, input: pointer, inputLen: uint32, output: pointer, outputLen: uint32, returned: ptr uint32, overlapped: pointer, routine: pointer): int32 {.importc: "WSAIoctl", stdcall.}
proc wgetaddrinfo(node, service: cstring, hints: ptr AddrInfo, res: var ptr AddrInfo): int32 {.importc: "getaddrinfo", stdcall.}
proc wfreeaddrinfo(res: ptr AddrInfo) {.importc: "freeaddrinfo", stdcall.}
proc wgetnameinfo(address: pointer, length: int32, host: cstring, hostLen: uint32, service: cstring, serviceLen: uint32, flags: int32): int32 {.importc: "getnameinfo", stdcall.}
proc wgethostname(name: cstring, length: int32): int32 {.importc: "gethostname", stdcall.}
proc wgethostbyname(name: cstring): ptr HostEnt {.importc: "gethostbyname", stdcall.}
proc winetAddr(text: cstring): uint32 {.importc: "inet_addr", stdcall.}
proc winetPton(family: int32, text: cstring, dst: pointer): int32 {.importc: "inet_pton", stdcall.}
proc winetNtop(family: int32, src: pointer, dst: cstring, size: uint): cstring {.importc: "inet_ntop", stdcall.}
proc getAdaptersAddresses(family: uint32, flags: uint32, reserved: pointer, addresses: pointer, size: var uint32): uint32 {.importc: "GetAdaptersAddresses", stdcall.}

proc socketErrno(code: int32): int32 {.raises: [].} =
  threadErrno() =
    case code
    of 10004: 4
    of 10009: 9
    of 10013: 13
    of 10014: 14
    of 10022: 22
    of 10024: 24
    of 10035: 11
    of 10036: 115
    of 10037: 114
    of 10038: 88
    of 10040: 90
    of 10042: 92
    of 10043: 93
    of 10047: 97
    of 10048: 98
    of 10049: 99
    of 10050: 100
    of 10051: 101
    of 10053: 103
    of 10054: 104
    of 10055: 105
    of 10056: 106
    of 10057: 107
    of 10060: 110
    of 10061: 111
    of 10065: 113
    else: 5
  -1

proc socketError(): int32 {.raises: [].} =
  socketErrno(wsaGetLastError())

proc badDescriptor(): int32 {.raises: [].} =
  threadErrno() = 9
  -1

proc sock(fd: int32): ptr FdRec {.raises: [].} =
  result = fdGet(fd)
  if result != nil and result.kind != fdSocket:
    result = nil

proc familyIn(family: int32): int32 =
  if family == int32(afInet6Linux): int32(afInet6Win) else: family

proc familyOut(family: int32): int32 =
  if family == int32(afInet6Win): int32(afInet6Linux) else: family

type AddressBuf = array[128, uint8]

proc addressIn(address: pointer, length: uint32, into: var AddressBuf): int32 =
  let n = min(int(length), into.len)
  if address != nil and n > 0:
    copyMem(addr into[0], address, n)
    if n >= 2 and cast[ptr uint16](addr into[0])[] == afInet6Linux:
      cast[ptr uint16](addr into[0])[] = afInet6Win
  int32(n)

proc addressOut(address: pointer, length: int) =
  if address != nil and length >= 2 and cast[ptr uint16](address)[] == afInet6Win:
    cast[ptr uint16](address)[] = afInet6Linux

proc optionIn(level: int32, name: int32, winLevel: var int32, winName: var int32): bool =
  case level
  of 1:
    winLevel = 0xffff
    case name
    of 2: winName = 0x4
    of 4: winName = 0x1007
    of 6: winName = 0x20
    of 7: winName = 0x1001
    of 8: winName = 0x1002
    of 9: winName = 0x8
    of 13: winName = 0x80
    of 20: winName = 0x1006
    of 21: winName = 0x1005
    else: return false
  of 0:
    winLevel = 0
    case name
    of 2: winName = 4
    of 3: winName = 2
    of 32: winName = 9
    of 33: winName = 10
    of 34: winName = 11
    of 35: winName = 12
    of 36: winName = 13
    else: return false
  of 41:
    winLevel = 41
    case name
    of 16: winName = 4
    of 17: winName = 9
    of 18: winName = 10
    of 19: winName = 11
    of 20: winName = 12
    of 21: winName = 13
    of 26: winName = 27
    else: return false
  of 6:
    winLevel = 6
    if name != 1:
      return false
    winName = 1
  else:
    return false
  true

proc hookSocket(domain: int32, kind: int32, protocol: int32): int32 {.nimcall, raises: [].} =
  let s = wsocket(familyIn(domain), kind, protocol)
  if s == invalidSocket:
    return socketError()
  result = fdAlloc(fdSocket, s)
  if result < 0:
    discard wclosesocket(s)
    threadErrno() = 24
    return -1
  let rec = fdGet(result)
  rec.family = domain
  rec.datagram = kind == 2
  rec.bound = false
  if rec.datagram:

    var off = 0'u32
    var returned = 0'u32
    discard wsaIoctl(s, 0x9800000c'u32, addr off, 4, nil, 0, addr returned, nil, nil)

var shellLoopbackOnly*: bool

proc isLoopback(address: AddressBuf, n: int32): bool =
  let family = cast[ptr uint16](unsafeAddr address[0])[]
  if family == 2 and n >= 8:
    return address[4] == 127
  if family == afInet6Win and n >= 24:
    for i in 8 .. 22:
      if address[i] != 0:
        return false
    return address[23] == 1

  true

proc toLoopback(address: var AddressBuf, n: int32) =
  let family = cast[ptr uint16](addr address[0])[]
  if family == 2 and n >= 8:
    address[4] = 127
    address[5] = 0
    address[6] = 0
    address[7] = 1
  elif family == afInet6Win and n >= 24:
    for i in 8 .. 22:
      address[i] = 0
    address[23] = 1
    if n >= 28:

      for i in 24 .. 27:
        address[i] = 0

proc hookBind(fd: int32, address: pointer, length: uint32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  var buffer: AddressBuf
  let n = addressIn(address, length, buffer)
  if shellLoopbackOnly and not isLoopback(buffer, n):
    toLoopback(buffer, n)
  if wbind(rec.handle, addr buffer[0], n) != 0:
    return socketError()
  rec.bound = true
  0

proc bindHome(rec: ptr FdRec) =
  if shellLoopbackOnly and rec.datagram and not rec.bound:
    var home: AddressBuf
    var n = 16'i32
    if rec.family == int32(afInet6Linux):
      cast[ptr uint16](addr home[0])[] = afInet6Win
      n = 28
    else:
      cast[ptr uint16](addr home[0])[] = 2
    toLoopback(home, n)
    discard wbind(rec.handle, addr home[0], n)
    rec.bound = true

proc hookSetsockopt(fd: int32, level: int32, name: int32, value: pointer, length: uint32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  var winLevel, winName: int32
  if not optionIn(level, name, winLevel, winName):
    threadErrno() = 92
    return -1
  if shellLoopbackOnly and ((level == 0 and (name == 35 or name == 36)) or (level == 41 and (name == 20 or name == 21))):

    return 0
  if level == 1 and name == 13 and length < 8:

    threadErrno() = 22
    return -1
  if level == 1 and (name == 20 or name == 21) and length >= 8:

    let tv = cast[ptr array[2, int32]](value)
    var ms = uint32(tv[0]) * 1000 + uint32(tv[1]) div 1000
    return if wsetsockopt(rec.handle, winLevel, winName, addr ms, 4) != 0: socketError() else: 0
  if level == 1 and name == 13:
    let linger = cast[ptr array[2, int32]](value)
    var packed = [uint16(linger[0]), uint16(linger[1])]
    return if wsetsockopt(rec.handle, winLevel, winName, addr packed[0], 4) != 0: socketError() else: 0
  if wsetsockopt(rec.handle, winLevel, winName, value, int32(length)) != 0: socketError() else: 0

proc hookGetsockopt(fd: int32, level: int32, name: int32, value: pointer, length: var uint32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  var winLevel, winName: int32
  if not optionIn(level, name, winLevel, winName):
    threadErrno() = 92
    return -1
  var n = int32(length)
  if wgetsockopt(rec.handle, winLevel, winName, value, addr n) != 0:
    return socketError()
  length = uint32(n)
  0

proc hookGetsockname(fd: int32, address: pointer, length: var uint32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  var n = int32(length)
  if wgetsockname(rec.handle, address, addr n) != 0:
    return socketError()
  length = uint32(n)
  addressOut(address, n)
  0

proc hookRecvfrom(fd: int32, buffer: pointer, length: uint32, flags: int32, address: pointer, addressLength: var uint32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  let s = rec.handle
  var n = int32(addressLength)
  var received: int32
  var code: int32
  if rec.nonBlocking:
    received = wrecvfrom(s, buffer, int32(length), 0, address, addr n)
    if received < 0:
      return socketError()
  else:

    blocking:
      received = wrecvfrom(s, buffer, int32(length), 0, address, addr n)
      code = wsaGetLastError()
    if received < 0:
      return socketErrno(code)
  addressLength = uint32(n)
  addressOut(address, n)
  received

proc hookSendto(fd: int32, buffer: pointer, length: uint32, flags: int32, address: pointer, addressLength: uint32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  var target: AddressBuf
  let n = addressIn(address, addressLength, target)
  if shellLoopbackOnly and address != nil and not isLoopback(target, n):

    return int32(length)
  bindHome(rec)
  let sent = wsendto(rec.handle, buffer, int32(length), 0, addr target[0], n)
  if sent < 0: socketError() else: sent

proc hookRecv(fd: int32, buffer: pointer, length: uint32, flags: int32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  let s = rec.handle
  if rec.nonBlocking:
    result = wrecv(s, buffer, int32(length), 0)
    if result < 0:
      return socketError()
  else:
    var code: int32
    blocking:
      result = wrecv(s, buffer, int32(length), 0)
      code = wsaGetLastError()
    if result < 0:
      result = socketErrno(code)

proc hookSend(fd: int32, buffer: pointer, length: uint32, flags: int32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  let s = rec.handle
  var code: int32
  blocking:
    result = wsend(s, buffer, int32(length), 0)
    code = wsaGetLastError()
  if result < 0:
    result = socketErrno(code)

proc hookConnect(fd: int32, address: pointer, length: uint32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  var target: AddressBuf
  let n = addressIn(address, length, target)
  bindHome(rec)
  let s = rec.handle
  var code: int32
  blocking:
    result = wconnect(s, addr target[0], n)
    code = wsaGetLastError()
  if result != 0:
    result = socketErrno(code)

proc hookListen(fd: int32, backlog: int32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  if wlisten(rec.handle, backlog) != 0: socketError() else: 0

proc hookAccept(fd: int32, address: pointer, addressLength: var uint32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  let s = rec.handle
  let family = rec.family
  var n = int32(addressLength)
  var accepted: Socket
  var code: int32
  blocking:
    accepted = waccept(s, address, addr n)
    code = wsaGetLastError()
  if accepted == invalidSocket:
    return socketErrno(code)
  addressLength = uint32(n)
  addressOut(address, n)
  result = fdAlloc(fdSocket, accepted)
  if result < 0:
    discard wclosesocket(accepted)
    threadErrno() = 24
    return -1
  fdGet(result).family = family

proc hookShutdown(fd: int32, how: int32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  if wshutdown(rec.handle, how) != 0: socketError() else: 0

proc hookFcntl(fd: int32, command: int32, argument: int32): int32 {.nimcall, raises: [].} =
  let rec = sock(fd)
  if rec == nil:
    return badDescriptor()
  case command
  of 3:
    result = if rec.nonBlocking: 0x800 else: 0
  of 4:
    var mode = if (argument and 0x800) != 0: 1'u32 else: 0'u32
    if wioctlsocket(rec.handle, cast[int32](0x8004667e'u32), addr mode) != 0:
      return socketError()
    rec.nonBlocking = mode != 0
    result = 0
  else:
    threadErrno() = 22
    result = -1

type
  Interface* = object
    name*: string
    address*: uint32
    mask*: uint32
    broadcast*: uint32

proc interfaces*(): seq[Interface] {.raises: [].} =
  var size = 32768'u32
  var buffer = newSeq[uint8](int(size))
  if getAdaptersAddresses(2, 0, nil, addr buffer[0], size) != 0:
    buffer.setLen(int(size))
    if getAdaptersAddresses(2, 0, nil, addr buffer[0], size) != 0:
      return
  var adapter = cast[ptr AdapterAddresses](addr buffer[0])
  var index = 0
  while adapter != nil:
    if adapter.operStatus == 1:
      var unicast = adapter.firstUnicast
      while unicast != nil:
        let sa = cast[ptr UncheckedArray[uint8]](unicast.address.address)
        if sa != nil and cast[ptr uint16](sa)[] == 2:
          var item = Interface(name: (if adapter.ifType == 24: "lo" else: "eth" & $index))
          copyMem(addr item.address, addr sa[4], 4)
          let prefix = int(unicast.onLinkPrefixLength)
          var hostMask = 0'u32
          if prefix > 0 and prefix <= 32:
            hostMask = 0xffffffff'u32 shl (32 - prefix)

          item.mask = ((hostMask and 0xff) shl 24) or ((hostMask and 0xff00) shl 8) or ((hostMask shr 8) and 0xff00) or (hostMask shr 24)
          item.broadcast = item.address or not item.mask
          result.add item
          if adapter.ifType != 24:
            inc index
        unicast = unicast.next
    adapter = adapter.next

type
  IfReq = object
    name: array[16, char]
    family: uint16
    port: uint16
    address: uint32
    pad: array[8, uint8]
  IfConf = object
    len: int32
    buf: pointer

proc setName(req: var IfReq, name: string) =
  for i in 0 ..< min(name.len, 15):
    req.name[i] = name[i]

proc hookIoctl(fd: int32, request: uint32, argument: pointer): int32 {.nimcall, raises: [].} =
  if sock(fd) == nil:
    return badDescriptor()
  case request
  of 0x8912'u32:
    let conf = cast[ptr IfConf](argument)
    let list = cast[ptr UncheckedArray[IfReq]](conf.buf)
    let room = int(conf.len) div 32
    var count = 0
    for item in interfaces():
      if count >= room:
        break
      list[count] = IfReq(family: 2, address: item.address)
      setName(list[count], item.name)
      inc count
    conf.len = int32(count * 32)
    0
  of 0x891b'u32:
    let req = cast[ptr IfReq](argument)
    let wanted = $cast[cstring](addr req.name[0])
    for item in interfaces():
      if item.name == wanted:
        req.family = 2
        req.address = item.mask
        return 0
    threadErrno() = 19
    -1
  else:
    threadErrno() = 22
    -1

proc setIn(bits: ptr LibcFdSet, nfds: int32, win: var WinFdSet, map: var array[64, int32]) =
  win.count = 0
  if bits == nil:
    return
  for fd in 0 ..< min(int(nfds), maxFds):
    if (bits.bits[fd shr 3] and (1'u8 shl (fd and 7))) != 0:
      let rec = sock(int32(fd))
      if rec != nil and win.count < 64:
        map[win.count] = int32(fd)
        win.sockets[win.count] = rec.handle
        inc win.count

proc setOut(bits: ptr LibcFdSet, win: WinFdSet, sent: uint32, handles: array[64, Socket], map: array[64, int32]) =
  if bits == nil:
    return
  zeroMem(bits, sizeof(LibcFdSet))
  for i in 0 ..< int(win.count):
    for k in 0 ..< int(sent):
      if handles[k] == win.sockets[i]:
        let fd = int(map[k])
        bits.bits[fd shr 3] = bits.bits[fd shr 3] or (1'u8 shl (fd and 7))

proc hookSelect(nfds: int32, readfds: ptr LibcFdSet, writefds: ptr LibcFdSet, exceptfds: ptr LibcFdSet, timeout: var LibcTimeval): int32 {.nimcall, raises: [].} =
  var readSet, writeSet, exceptSet: WinFdSet
  var readMap, writeMap, exceptMap: array[64, int32]
  setIn(readfds, nfds, readSet, readMap)
  setIn(writefds, nfds, writeSet, writeMap)
  setIn(exceptfds, nfds, exceptSet, exceptMap)
  let readSent = readSet
  let writeSent = writeSet
  let exceptSent = exceptSet
  var tv = WinTimeval(sec: timeout.sec, usec: timeout.usec)
  let wait = int64(timeout.sec) * 1000 + int64(timeout.usec) div 1000
  if readSet.count == 0 and writeSet.count == 0 and exceptSet.count == 0:

    blocking:
      sleep(uint32(max(wait, 0)))
    timeout.sec = 0
    timeout.usec = 0
    return 0
  let started = realtimeNs()
  var code: int32
  blocking:
    result = wselect(0, (if readSet.count != 0: addr readSet else: nil), (if writeSet.count != 0: addr writeSet else: nil),
      (if exceptSet.count != 0: addr exceptSet else: nil), addr tv)
    code = wsaGetLastError()
  if result < 0:
    return socketErrno(code)
  if readSent.count == 0: readSet.count = 0
  if writeSent.count == 0: writeSet.count = 0
  if exceptSent.count == 0: exceptSet.count = 0
  setOut(readfds, readSet, readSent.count, readSent.sockets, readMap)
  setOut(writefds, writeSet, writeSent.count, writeSent.sockets, writeMap)
  setOut(exceptfds, exceptSet, exceptSent.count, exceptSent.sockets, exceptMap)

  let left = max(wait * 1000 - (realtimeNs() - started) div 1000, 0)
  timeout.sec = int32(left div 1000000)
  timeout.usec = int32(left mod 1000000)

proc copyEntries(res: ptr AddrInfo, entries: var seq[LibcAddrInfo]) =
  var item = res
  while item != nil:
    var entry = LibcAddrInfo(flags: item.flags, family: familyOut(item.family), socktype: item.socktype,
      protocol: item.protocol, addressLength: uint32(item.addrLen))
    let n = min(int(item.addrLen), entry.address.len)
    if item.address != nil and n > 0:
      copyMem(addr entry.address[0], item.address, n)
      addressOut(addr entry.address[0], n)
    entries.add entry
    item = item.next

proc hookGetaddrinfoHints(node: cstring, service: cstring, flags: int32, family: int32, socktype: int32, protocol: int32, entries: var seq[LibcAddrInfo]): int32 {.nimcall, raises: [].} =
  var hints = AddrInfo(flags: flags, family: familyIn(family), socktype: socktype, protocol: protocol)
  var res: ptr AddrInfo
  var code: int32
  blocking:
    code = wgetaddrinfo(node, service, addr hints, res)
  if code != 0:
    return code
  copyEntries(res, entries)
  wfreeaddrinfo(res)
  0

proc hookGetaddrinfo(node: string, entries: var seq[LibcAddrInfo]): int32 {.nimcall, raises: [].} =
  var res: ptr AddrInfo
  var code: int32
  let name = node
  blocking:
    code = wgetaddrinfo(cstring(name), nil, nil, res)
  if code != 0:
    return code
  copyEntries(res, entries)
  wfreeaddrinfo(res)
  0

proc hookGetnameinfo(address: pointer, addressLength: uint32, hostLength: uint32, flags: int32, host: var string): int32 {.nimcall, raises: [].} =
  var source: AddressBuf
  let n = addressIn(address, addressLength, source)
  var buffer = newString(max(int(hostLength), 1))
  var code: int32
  blocking:
    code = wgetnameinfo(addr source[0], n, cstring(buffer), hostLength, nil, 0, flags)
  if code != 0:
    return code
  host = $cstring(buffer)
  0

proc hookGethostname(name: var string): int32 {.nimcall, raises: [].} =
  var buffer: array[256, char]
  if wgethostname(cast[cstring](addr buffer[0]), 255) != 0:
    return socketError()
  name = $cast[cstring](addr buffer[0])
  0

proc hookGethostbyname(name: cstring, address: var uint32): bool {.nimcall, raises: [].} =
  var host: ptr HostEnt
  blocking:
    host = wgethostbyname(name)
  if host == nil or host.addrList == nil or host.addrList[0] == nil:
    return false
  address = host.addrList[0][]
  true

proc hookInetPton(family: int32, text: string, dst: pointer): int32 {.nimcall, raises: [].} =
  winetPton(familyIn(family), cstring(text), dst)

proc hookInetNtop(family: int32, src: pointer, size: uint32, text: var string): bool {.nimcall, raises: [].} =
  var buffer = newString(max(int(size), 1))
  if winetNtop(familyIn(family), src, cstring(buffer), uint(size)) == nil:
    return false
  text = $cstring(buffer)
  true

proc installSocketHooks*() =
  var data: WsaData
  discard wsaStartup(0x0202, data)
  nbSocketClose = proc (rec: ptr FdRec): int32 {.nimcall, raises: [].} =
    if wclosesocket(rec.handle) != 0: socketError() else: 0
  nbLibcSocketHook = hookSocket
  nbLibcBindHook = hookBind
  nbLibcSetsockoptHook = hookSetsockopt
  nbLibcGetsockoptHook = hookGetsockopt
  nbLibcGetsocknameHook = hookGetsockname
  nbLibcRecvfromHook = hookRecvfrom
  nbLibcSendtoHook = hookSendto
  nbLibcRecvHook = hookRecv
  nbLibcSendHook = hookSend
  nbLibcConnectHook = hookConnect
  nbLibcListenHook = hookListen
  nbLibcAcceptHook = hookAccept
  nbLibcShutdownHook = hookShutdown
  nbLibcFcntlHook = hookFcntl
  nbLibcIoctlHook = hookIoctl
  nbLibcSelectHook = hookSelect
  nbLibcGetaddrinfoHintsHook = hookGetaddrinfoHints
  nbLibcGetaddrinfoHook = hookGetaddrinfo
  nbLibcGetnameinfoHook = hookGetnameinfo
  nbLibcGethostnameHook = hookGethostname
  nbLibcGethostbynameHook = hookGethostbyname
  nbLibcInetAddrHook = proc (text: string): uint32 {.nimcall, raises: [].} = winetAddr(cstring(text))
  nbLibcInetPtonHook = hookInetPton
  nbLibcInetNtopHook = hookInetNtop
