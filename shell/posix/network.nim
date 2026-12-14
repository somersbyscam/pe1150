import api

{.compile: "sockets.c".}

type AddrInfo {.importc: "struct addrinfo", header: "<netdb.h>", bycopy.} = object
  flags {.importc: "ai_flags".}: cint
  family {.importc: "ai_family".}: cint
  socktype {.importc: "ai_socktype".}: cint
  protocol {.importc: "ai_protocol".}: cint
  addrLen {.importc: "ai_addrlen".}: uint32
  address {.importc: "ai_addr".}: pointer
  next {.importc: "ai_next".}: ptr AddrInfo

var noSignal {.importc: "MSG_NOSIGNAL", header: "<sys/socket.h>".}: cint

proc listInterfaces(addresses, broadcasts: ptr uint32, capacity: cint): cint {.importc: "synInterfaces", cdecl.}
proc selectBits(count: cint, readBits, writeBits, exceptBits: pointer, seconds, microseconds: var int32): cint {.importc: "synSocketSelect", cdecl.}
proc resolveHost(name: cstring, address: var uint32): cint {.importc: "synHostAddress", cdecl.}

proc interfaces*(): seq[tuple[address, broadcast: uint32]] {.raises: [].} =
  var addresses, broadcasts: array[64, uint32]
  let count = listInterfaces(addr addresses[0], addr broadcasts[0], cint(addresses.len))
  for i in 0 ..< count:
    result.add (addresses[i], broadcasts[i])

proc cSocket(domain: int32, kind: int32, protocol: int32): cint {.importc: "socket", header: "<sys/socket.h>".}
proc cBind(fd: int32, address: pointer, length: uint32): cint {.importc: "bind", header: "<sys/socket.h>".}
proc cSetsockopt(fd: int32, level: int32, name: int32, value: pointer, length: uint32): cint {.importc: "synSocketOption", cdecl.}
proc cGetsockopt(fd: int32, level: int32, name: int32, value: pointer, length: var uint32): cint {.importc: "getsockopt", header: "<sys/socket.h>".}
proc cGetsockname(fd: int32, address: pointer, length: var uint32): cint {.importc: "getsockname", header: "<sys/socket.h>".}
proc cRecvfrom(fd: int32, buffer: pointer, length: csize_t, flags: int32, address: pointer, addressLength: var uint32): int {.importc: "recvfrom", header: "<sys/socket.h>".}
proc cSendto(fd: int32, buffer: pointer, length: csize_t, flags: int32, address: pointer, addressLength: uint32): int {.importc: "sendto", header: "<sys/socket.h>".}
proc cRecv(fd: int32, buffer: pointer, length: csize_t, flags: int32): int {.importc: "recv", header: "<sys/socket.h>".}
proc cSend(fd: int32, buffer: pointer, length: csize_t, flags: int32): int {.importc: "send", header: "<sys/socket.h>".}
proc cConnect(fd: int32, address: pointer, length: uint32): cint {.importc: "connect", header: "<sys/socket.h>".}
proc cListen(fd: int32, backlog: int32): cint {.importc: "listen", header: "<sys/socket.h>".}
proc cAccept(fd: int32, address: pointer, addressLength: var uint32): cint {.importc: "accept", header: "<sys/socket.h>".}
proc cShutdown(fd: int32, how: int32): cint {.importc: "shutdown", header: "<sys/socket.h>".}
proc cFcntl(fd: int32, command: int32, argument: int32): cint {.importc: "fcntl", header: "<fcntl.h>".}
proc cIoctl(fd: int32, request: uint32, argument: pointer): cint {.importc: "synSocketIoctl", cdecl.}

proc getAddresses(node, service: cstring, hints: ptr AddrInfo, res: var ptr AddrInfo): cint {.importc: "getaddrinfo", header: "<netdb.h>".}
proc freeAddresses(res: ptr AddrInfo) {.importc: "freeaddrinfo", header: "<netdb.h>".}
proc getName(address: pointer, length: uint32, host: cstring, hostLen: uint32, service: cstring, serviceLen: uint32, flags: cint): cint {.importc: "getnameinfo", header: "<netdb.h>".}
proc getHostname(name: cstring, length: csize_t): cint {.importc: "gethostname", header: "<unistd.h>".}
proc inetAddr(text: cstring): uint32 {.importc: "inet_addr", header: "<arpa/inet.h>".}
proc inetPton(family: cint, text: cstring, dst: pointer): cint {.importc: "inet_pton", header: "<arpa/inet.h>".}
proc inetNtop(family: cint, src: pointer, dst: cstring, size: uint32): cstring {.importc: "inet_ntop", header: "<arpa/inet.h>".}

proc hookSocket(domain: int32, kind: int32, protocol: int32): int32 {.nimcall, raises: [].} =
  cSocket(domain, kind, protocol)

proc hookBind(fd: int32, address: pointer, length: uint32): int32 {.nimcall, raises: [].} =
  cBind(fd, address, length)

proc hookSetsockopt(fd: int32, level: int32, name: int32, value: pointer, length: uint32): int32 {.nimcall, raises: [].} =
  cSetsockopt(fd, level, name, value, length)

proc hookGetsockopt(fd: int32, level: int32, name: int32, value: pointer, length: var uint32): int32 {.nimcall, raises: [].} =
  cGetsockopt(fd, level, name, value, length)

proc hookGetsockname(fd: int32, address: pointer, length: var uint32): int32 {.nimcall, raises: [].} =
  cGetsockname(fd, address, length)

proc hookRecvfrom(fd: int32, buffer: pointer, length: uint32, flags: int32, address: pointer, addressLength: var uint32): int32 {.nimcall, raises: [].} =
  int32(cRecvfrom(fd, buffer, csize_t(length), flags, address, addressLength))

proc hookSendto(fd: int32, buffer: pointer, length: uint32, flags: int32, address: pointer, addressLength: uint32): int32 {.nimcall, raises: [].} =
  int32(cSendto(fd, buffer, csize_t(length), flags, address, addressLength))

proc hookRecv(fd: int32, buffer: pointer, length: uint32, flags: int32): int32 {.nimcall, raises: [].} =
  int32(cRecv(fd, buffer, csize_t(length), flags))

proc hookSend(fd: int32, buffer: pointer, length: uint32, flags: int32): int32 {.nimcall, raises: [].} =
  int32(cSend(fd, buffer, csize_t(length), flags or noSignal))

proc hookConnect(fd: int32, address: pointer, length: uint32): int32 {.nimcall, raises: [].} =
  cConnect(fd, address, length)

proc hookListen(fd: int32, backlog: int32): int32 {.nimcall, raises: [].} =
  cListen(fd, backlog)

proc hookAccept(fd: int32, address: pointer, addressLength: var uint32): int32 {.nimcall, raises: [].} =
  cAccept(fd, address, addressLength)

proc hookShutdown(fd: int32, how: int32): int32 {.nimcall, raises: [].} =
  cShutdown(fd, how)

proc hookFcntl(fd: int32, command: int32, argument: int32): int32 {.nimcall, raises: [].} =
  cFcntl(fd, command, argument)

proc hookIoctl(fd: int32, request: uint32, argument: pointer): int32 {.nimcall, raises: [].} =
  cIoctl(fd, request, argument)

proc hookSelect(nfds: int32, readfds, writefds, exceptfds: ptr LibcFdSet, timeout: var LibcTimeval): int32 {.nimcall, raises: [].} =
  selectBits(nfds, readfds, writefds, exceptfds, timeout.sec, timeout.usec)

proc resolve(node, service: cstring, hints: ptr AddrInfo, entries: var seq[LibcAddrInfo]): int32 {.raises: [].} =
  var res: ptr AddrInfo
  let port = if service == nil or service[0] == '\0': nil else: service
  result = getAddresses(node, port, hints, res)
  if result != 0:
    return
  var item = res
  while item != nil:
    var entry = LibcAddrInfo(flags: item.flags, family: item.family, socktype: item.socktype, protocol: item.protocol)
    if item.address != nil and item.addrLen <= uint32(entry.address.len):
      entry.addressLength = item.addrLen
      copyMem(addr entry.address[0], item.address, int(item.addrLen))
      entries.add entry
    item = item.next
  if res != nil:
    freeAddresses(res)

proc hookGetaddrinfoHints(node, service: cstring, flags, family, socktype, protocol: int32, entries: var seq[LibcAddrInfo]): int32 {.nimcall, raises: [].} =
  var hints: AddrInfo
  hints.flags = flags
  hints.family = family
  hints.socktype = socktype
  hints.protocol = protocol
  resolve(node, service, addr hints, entries)

proc hookGetaddrinfo(node: string, entries: var seq[LibcAddrInfo]): int32 {.nimcall, raises: [].} =
  resolve(node.cstring, nil, nil, entries)

proc hookGetnameinfo(address: pointer, addressLength: uint32, hostLength: uint32, flags: int32, host: var string): int32 {.nimcall, raises: [].} =
  var buffer = newString(max(int(hostLength), 1))
  result = getName(address, addressLength, buffer.cstring, hostLength, nil, 0, flags)
  if result == 0:
    host = $buffer.cstring

proc hookGethostname(name: var string): int32 {.nimcall, raises: [].} =
  var buffer: array[256, char]
  result = getHostname(cast[cstring](addr buffer[0]), 255)
  if result == 0:
    name = $cast[cstring](addr buffer[0])

proc hookGethostbyname(name: cstring, address: var uint32): bool {.nimcall, raises: [].} =
  resolveHost(name, address) != 0

proc hookInetPton(family: int32, text: string, dst: pointer): int32 {.nimcall, raises: [].} =
  inetPton(family, text.cstring, dst)

proc hookInetNtop(family: int32, src: pointer, size: uint32, text: var string): bool {.nimcall, raises: [].} =
  var buffer = newString(max(int(size), 1))
  if inetNtop(family, src, buffer.cstring, size) == nil:
    return false
  text = $buffer.cstring
  true

proc installNetworkHooks*() =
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
  nbLibcInetAddrHook = proc (text: string): uint32 {.nimcall, raises: [].} = inetAddr(cstring(text))
  nbLibcInetPtonHook = hookInetPton
  nbLibcInetNtopHook = hookInetNtop
