import api

proc addConnectionStateListener(self: var UPNPInterface, listener: UPNPInterfaceConnectionStateListener) {.impl: "upnpinterface_addConnectionStateListener".} =
  self.listeners.add listener

proc removeConnectionStateListener(self: var UPNPInterface, listener: UPNPInterfaceConnectionStateListener) {.impl: "upnpinterface_removeConnectionStateListener".} =
  for i in 0 ..< self.listeners.len:
    if self.listeners[i] == listener:

      self.listeners.setLen(i)
      return

proc changeUpnpState(self: var UPNPInterface, a0: var UpnpState, a1: UpnpState, a2: int32, a3: int32, a4: string) {.impl: "upnpinterface_changeUpnpState".} =
  if a0 != a1:
    for listener in self.listeners:
      listener.onConnectionStateChange("UPNP", "UPNP", int32(ord(a0)), int32(ord(a1)), a3, a4)
    a0 = a1
    RakNetInstance.eventSequenceNumber += 1

proc queueResult(self: ptr UPNPInterface, callback: proc (a0: UPNPResult) {.closure, raises: [].}, result: UPNPResult) =
  let copy = result
  self.tasks.push(proc () {.closure, raises: [].} =
    callback(copy)
  )

proc startTimer(startLow: var uint32, startHigh: var uint32, timeoutLow: var uint32, timeoutHigh: var uint32) =
  let now = cast[uint64](systemClockNowNs())
  startLow = uint32(now and 0xffffffff'u64)
  startHigh = uint32(now shr 32)
  timeoutHigh = 0
  timeoutLow = 3

proc timedOut(startLow: uint32, startHigh: uint32, timeoutLow: uint32, timeoutHigh: uint32): bool =
  let now = systemClockNowNs()
  let start = cast[int64]((uint64(startHigh) shl 32) or uint64(startLow))
  let limit = cast[int64]((uint64(timeoutHigh) shl 32) or uint64(timeoutLow)) *% 1_000_000_000'i64
  limit < now -% start

proc createPortMapping(self: var UPNPInterface, a0: uint16, a1: cstring, a2: bool, a3: proc (a0: UPNPResult) {.closure, raises: [].}) {.impl: "upnpinterface_createPortMapping".} =
  let owner = addr self
  upnpCreatePortMappingAsync(a0, 3000, $a1, a2, proc (result: UPNPResult) {.closure, raises: [].} =
    owner.queueResult(a3, result)
  )

proc createIPv4PortMapping(self: var UPNPInterface, port: uint16) {.impl: "upnpinterface_createIPv4PortMapping".} =
  if self.portMappingv4.state != UpnpState(1) and not self.portMappingv4.pending:
    self.changeUpnpState(self.portMappingv4.state, UpnpState(1), 0, 0, "IPv4 Port Mapping")
    self.portMappingv4.pending = true
    let owner = addr self
    self.createPortMapping(port, cstring(UPNPInterface.mappingDescriptor), false, proc (result: UPNPResult) {.closure, raises: [].} =
      owner.portMappingv4.active = result.success
      owner.portMappingv4.result = result
      let code = int32(cast[int16](uint16(result.data[0x101]) or (uint16(result.data[0x102]) shl 8)))
      owner[].changeUpnpState(owner.portMappingv4.state, if result.success: UpnpState(3) else: UpnpState(4), 0, code, "IPv4 Port Mapping")
      owner.portMappingv4.pending = false
    )
    startTimer(self.portMappingv4.startLow, self.portMappingv4.startHigh, self.portMappingv4.timeoutLow, self.portMappingv4.timeoutHigh)
    self.portMappingv4.unk124 = false
    self.portMappingv4.unk111 = false

proc createIPv6PortMapping(self: var UPNPInterface, port: uint16) {.impl: "upnpinterface_createIPv6PortMapping".} =
  if self.portMappingv6.state != UpnpState(1) and not self.portMappingv6.pending:
    self.changeUpnpState(self.portMappingv6.state, UpnpState(1), 0, 0, "IPv6 Port Mapping")
    self.portMappingv6.pending = true
    let owner = addr self
    self.createPortMapping(port, cstring(UPNPInterface.mappingDescriptor), true, proc (result: UPNPResult) {.closure, raises: [].} =
      owner.portMappingv6.active = result.success
      owner.portMappingv6.result = result
      let code = int32(cast[int16](uint16(result.data[0x101]) or (uint16(result.data[0x102]) shl 8)))
      owner[].changeUpnpState(owner.portMappingv6.state, if result.success: UpnpState(3) else: UpnpState(4), 0, code, "IPv6 Port Mapping")
      owner.portMappingv6.pending = false
    )
    startTimer(self.portMappingv6.startLow, self.portMappingv6.startHigh, self.portMappingv6.timeoutLow, self.portMappingv6.timeoutHigh)
    self.portMappingv6.unk124 = false
    self.portMappingv6.unk111 = false

proc retrieveExternalIPv4(self: var UPNPInterface, callback: proc (a0: UPNPResult) {.closure, raises: [].}) {.impl: "upnpinterface_retrieveExternalIPv4".} =
  let owner = addr self
  upnpGetExternalIpAsync(3000, proc (result: UPNPResult) {.closure, raises: [].} =
    owner.queueResult(callback, result)
  )

proc retrieveExternalIPv4(self: var UPNPInterface) {.impl: "upnpinterface_retrieveExternalIPv4V2".} =
  if self.externalIP.state != UpnpState(1) and not self.externalIP.pending:
    self.changeUpnpState(self.externalIP.state, UpnpState(1), 0, 0, "Get External IPv4")
    self.externalIP.pending = true
    let owner = addr self
    self.retrieveExternalIPv4(proc (result: UPNPResult) {.closure, raises: [].} =
      owner.externalIP.active = result.success
      owner.externalIP.success = result.success
      copyMem(addr owner.externalIP.address[0], unsafeAddr result.data[0], 0x100)
      owner[].changeUpnpState(owner.externalIP.state, if result.success: UpnpState(3) else: UpnpState(4), 0, 0, "Get External IPv4")
      owner.externalIP.pending = false
    )
    startTimer(self.externalIP.startLow, self.externalIP.startHigh, self.externalIP.timeoutLow, self.externalIP.timeoutHigh)
    self.externalIP.unk120 = false
    self.externalIP.unk10d = false

proc getPortMappingv4(self: UPNPInterface): pointer {.impl: "upnpinterface_getPortMappingv4".} =
  unsafeAddr self.portMappingv4

proc getPortMappingv6(self: UPNPInterface): pointer {.impl: "upnpinterface_getPortMappingv6".} =
  unsafeAddr self.portMappingv6

proc getExternalIP(self: UPNPInterface): pointer {.impl: "upnpinterface_getExternalIP".} =
  unsafeAddr self.externalIP

proc tick(self: var UPNPInterface) {.impl: "upnpinterface_tick".} =
  var task: proc () {.closure, raises: [].}
  while pop[proc () {.closure, raises: [].}](self.tasks, task):
    task()
  if self.externalIP.state == UpnpState(1):
    if timedOut(self.externalIP.startLow, self.externalIP.startHigh, self.externalIP.timeoutLow, self.externalIP.timeoutHigh):
      self.externalIP.active = false
      self.externalIP.state = UpnpState(4)
  if self.portMappingv4.state == UpnpState(1):
    if timedOut(self.portMappingv4.startLow, self.portMappingv4.startHigh, self.portMappingv4.timeoutLow, self.portMappingv4.timeoutHigh):
      self.portMappingv4.active = false
      self.portMappingv4.state = UpnpState(4)
  if self.portMappingv6.state == UpnpState(1):
    if timedOut(self.portMappingv6.startLow, self.portMappingv6.startHigh, self.portMappingv6.timeoutLow, self.portMappingv6.timeoutHigh):
      self.portMappingv6.active = false
      self.portMappingv6.state = UpnpState(4)

proc stateToString(self: UPNPInterface, state: UpnpState): cstring {.impl: "upnpinterface_stateToString".} =
  const names = ["Startup".cstring, "UPNP Requested", "UPNP Started", "UPNP Succeeded", "UPNP Failed", "Invalid"]
  if uint32(ord(state)) < 6:
    return names[ord(state)]
  "UNKNOWN"
