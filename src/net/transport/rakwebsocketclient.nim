import api

proc wsFind(s: string, c: char, start: int): int =
  for i in start ..< s.len:
    if s[i] == c:
      return i
  -1

proc wsHeadersClear(self: var WsHttpHeaders) =
  self.state = 0
  self.headers.clear()
  self.name = ""
  self.value = ""
  self.statusLine = ""

proc wsHeadersAdd(self: var WsHttpHeaders, name: string, value: string) =
  if name notin self.headers:
    self.headers[name] = value

proc wsHeadersGet(self: WsHttpHeaders, name: string, value: var string): bool =
  if name in self.headers:
    value = self.headers.getOrDefault(name)
    return true
  false

proc wsHeadersStatusCode(self: WsHttpHeaders): string =
  let line = self.statusLine
  let first = wsFind(line, ' ', 0)
  if first < 0:
    return ""
  let second = wsFind(line, ' ', first + 1)
  if second < 0:
    return ""
  line[first + 1 ..< second]

proc wsHeadersParse(self: var WsHttpHeaders, stream: var RakBitStream): int32 =
  let count = (stream.numberOfBitsUsed + 7 - stream.readOffset) shr 3
  var i = 0'u32
  while i < count:
    var b = 0'u8
    discard stream.readAlignedBytes(addr b, 1)
    let c = char(b)
    case self.state
    of 0:
      if c == '\r':
        self.state = 1
      elif c == '\n':
        self.state = 8
        return 8
      else:
        self.statusLine.add(c)
    of 1:
      self.state = 2
      return 1
    of 2, 3:
      if self.state == 2:
        self.name = ""
        self.value = ""
        self.state = 3
      if c == '\r':
        if self.name.len != 0:
          self.state = 8
          return 8
        self.state = 6
      elif c == ':':
        self.valueIndex = 0
        self.state = 4
      elif c == '\n':
        self.state = 8
        return 8
      elif c >= 'A' and c <= 'Z':
        self.name.add(char(b + 0x20))
      else:
        self.name.add(c)
    of 4:
      let index = self.valueIndex
      self.valueIndex = index + 1
      if c == '\r':
        self.state = 5
      elif c == ' ' and index == 0:
        discard
      elif c == '\n':
        self.state = 8
        return 8
      else:
        self.value.add(c)
    of 5:
      if c != '\n':
        self.state = 8
        return 8
      wsHeadersAdd(self, self.name, self.value)
      self.state = 2
    of 6:
      if c != '\n':
        self.state = 8
        return 8
      self.state = 7
    else:
      discard
    inc i
  self.state

proc transmitFrame(self: RakWebSocketClient, data: ptr uint8, size: uint32, opCode: OpCode, fin: bool) =
  var stream: RakBitStream
  construct(stream)
  var mask = self.random.genrand_int32()
  while mask == 0:
    mask = self.random.genrand_int32()
  RakWebSocketDataFrame.writeFrameToStream(stream, data, size, opCode, fin, mask)
  self.proxy.send(cast[cstring](stream.data), (stream.numberOfBitsUsed + 7) shr 3, self.address)
  destruct(stream)

proc construct(self: RakWebSocketClient, proxy: TcpProxy) {.impl: "rakwebsocketclient_construct".} =
  let self {.cursor.} = self
  self.proxy = proxy
  construct(self.address)
  construct(self.readStream)
  self.closeReason = ""
  self.closeCode = 1000
  self.errored = false
  self.maxFrameSize = 0xffffffff'u32
  construct(self.parser, true)
  self.activeSubProtocol = ""
  self.onMessage = nil
  self.onClose = nil
  self.onConnected = nil
  self.uri = ""
  self.scheme = ""
  self.authority = ""
  self.host = ""
  self.path = ""
  self.key = ""
  self.request = ""
  self.statusCode = ""
  self.headers = WsHttpHeaders()
  construct(self.random)
  self.timer = RakWebSocketClientHandshakeTimer()
  self.subProtocols = @[]
  self.reset()
  self.parser.setOnFailHandler(proc (reason: string, code: CloseStatusCode) {.closure, raises: [].} =
    self.fail(reason, code))

proc reset(self: RakWebSocketClient) {.impl: "rakwebsocketclient_reset".} =
  self.port = 0
  self.address = rakUnassignedSystemAddress()
  self.state = 0
  self.activeSubProtocol = ""
  self.uri = ""
  self.scheme = ""
  self.authority = ""
  self.host = ""
  self.path = ""
  self.secure = false
  self.key = ""
  self.request = ""
  self.statusCode = ""
  wsHeadersClear(self.headers)
  self.subProtocols.setLen(0)
  self.readStream.reset()

proc destruct(self: RakWebSocketClient) {.impl: "rakwebsocketclient_destruct".} =
  if self.proxy != nil:
    self.proxy.close(self.address)
  self.subProtocols = @[]
  destruct(self.parser)
  destruct(self.readStream)
  if self.proxy != nil:
    self.proxy.destruct()
  self.proxy = nil

proc connect(self: RakWebSocketClient, uri: string): uint8 {.impl: "rakwebsocketclient_connect".} =
  self.connect(uri, @[])

proc connect(self: RakWebSocketClient, uri: string, subProtocols: seq[string]): uint8 {.impl: "rakwebsocketclient_connectV2".} =
  if self.state != 0:
    return 2
  self.reset()
  self.errored = false
  self.subProtocols = subProtocols
  self.splitWebSocketURI(uri, self.scheme, self.authority, self.path)
  if self.validateWebSocketURI():
    var resolved: RakSystemAddress
    construct(resolved)
    if resolved.fromStringExplicitPort(cstring(self.host), self.port, 4):
      self.host = $cast[cstring](resolved.toString(false, '|'))
      self.uri = uri
      self.state = 2
      self.address = self.proxy.connect(self.host, self.port)
      return 3
  if self.onClose != nil:
    self.onClose(CloseStatusCode(int32(self.closeCode)), self.closeReason)
  1

proc splitWebSocketURI(self: RakWebSocketClient, uri: string, scheme: var string, authority: var string, path: var string) {.impl: "rakwebsocketclient_splitWebSocketURI".} =
  scheme = ""
  authority = ""
  path = ""
  var start = 0
  let ws = RakWebSocketClient.wsScheme
  let wss = RakWebSocketClient.wssScheme

  if uri.len >= ws.len and uri[0 ..< ws.len] == ws:
    start = ws.len
    scheme = uri[0 ..< start]
  elif uri.len >= wss.len and uri[0 ..< wss.len] == wss:
    start = wss.len
    scheme = uri[0 ..< start]
  var slash = start
  while slash < uri.len and uri[slash] != '/':
    inc slash
  authority = uri[start ..< slash]
  if slash + 1 <= uri.len:
    path = uri[slash + 1 ..< uri.len]

proc validateWebSocketURI(self: RakWebSocketClient): bool {.impl: "rakwebsocketclient_validateWebSocketURI".} =
  self.secure = false
  if self.scheme == RakWebSocketClient.wssScheme:
    self.secure = true
    self.fail("Invalid URI: Secure websockets not supported.", CloseStatusCode(0x3ea))
    return false
  if self.scheme != RakWebSocketClient.wsScheme:
    self.fail("Invalid URI: not a valid websocket scheme.", CloseStatusCode(0x3ea))
    return false
  if self.authority.len == 0:
    self.fail("Invalid URI: domain not provided.", CloseStatusCode(0x3ea))
    return false
  if self.path.len == 0:
    self.path = "/"
  if wsFind(self.path, '#', 0) >= 0:
    self.fail("Invalid URI: fragments aren't allowed in websocket URIs.", CloseStatusCode(0x3ea))
    return false
  self.host = self.authority
  let colon = wsFind(self.authority, ':', 0)
  if colon < 0:
    self.port = if not self.secure: 0x50'u16 else: 0x1bb'u16
  else:
    self.host = self.authority[0 ..< colon]
    let portStart = colon + 1
    if self.authority.len < portStart or self.authority.len - portStart == 0:
      self.fail("Invalid URI: expected port number but not provided.", CloseStatusCode(0x3ea))
      return false
    var value = -1'i32
    if Util.toInt(self.authority[portStart ..< self.authority.len], value, 0, 0xffff) != 0:
      self.fail("Invalid URI: specified port number is not valid.", CloseStatusCode(0x3ea))
      return false
    self.port = uint16(value)
  true

proc resolveURI(self: RakWebSocketClient): bool {.impl: "rakwebsocketclient_resolveURI".} =
  var resolved: RakSystemAddress
  construct(resolved)
  let ok = resolved.fromStringExplicitPort(cstring(self.host), self.port, 4)
  if ok:
    self.host = $cast[cstring](resolved.toString(false, '|'))
  ok

proc invokeOnCloseHandler(self: RakWebSocketClient) {.impl: "rakwebsocketclient_invokeOnCloseHandler".} =
  if self.onClose != nil:
    self.onClose(CloseStatusCode(int32(self.closeCode)), self.closeReason)

proc close(self: RakWebSocketClient, closeTcp: bool, notify: bool) {.impl: "rakwebsocketclient_close".} =
  self.close(CloseStatusCode(1000))
  if closeTcp:
    self.proxy.close(self.address)
    if notify and self.onClose != nil:
      self.onClose(CloseStatusCode(int32(self.closeCode)), self.closeReason)
    self.reset()

proc close(self: RakWebSocketClient, code: CloseStatusCode) {.impl: "rakwebsocketclient_closeV2".} =
  if uint32(self.state) > 1:
    if uint32(self.state) - 3 < 3:
      discard self.sendCloseFrame(code, "")
    self.closeCode = uint16(int32(code) and 0xffff)
    self.state = 1

proc processClosingHandshake(self: RakWebSocketClient, notify: bool) {.impl: "rakwebsocketclient_processClosingHandshake".} =
  self.proxy.close(self.address)
  if notify and self.onClose != nil:
    self.onClose(CloseStatusCode(int32(self.closeCode)), self.closeReason)
  self.reset()

proc send(self: RakWebSocketClient, message: string): bool {.impl: "rakwebsocketclient_send".} =
  let ready = self.state == 5
  if ready:
    discard self.sendTextFrame(message)
  ready

proc isReady(self: RakWebSocketClient): bool {.impl: "rakwebsocketclient_isReady".} =
  self.state == 5

proc sendTextFrame(self: RakWebSocketClient, message: string): bool {.impl: "rakwebsocketclient_sendTextFrame".} =
  let text = Util.utf8substring(message, 0, Util.utf8len(message, true))
  discard self.sendNonControlFrame(cast[ptr uint8](cstring(text)), uint64(text.len), OpCode(1))
  true

proc sendBinary(self: RakWebSocketClient, data: ptr uint8, size: uint64): bool {.impl: "rakwebsocketclient_sendBinary".} =
  let ready = self.state == 5
  if ready:
    discard self.sendNonControlFrame(data, size, OpCode(2))
  ready

proc sendBinaryFrame(self: RakWebSocketClient, data: ptr uint8, size: uint64): bool {.impl: "rakwebsocketclient_sendBinaryFrame".} =
  discard self.sendNonControlFrame(data, size, OpCode(2))
  true

proc isDisconnected(self: RakWebSocketClient): bool {.impl: "rakwebsocketclient_isDisconnected".} =
  self.state == 0

proc isConnecting(self: RakWebSocketClient): bool {.impl: "rakwebsocketclient_isConnecting".} =
  uint32(self.state - 2) < 3

proc isNegotiating(self: RakWebSocketClient): bool {.impl: "rakwebsocketclient_isNegotiating".} =
  uint32(self.state - 3) < 2

proc hasErrored(self: RakWebSocketClient): bool {.impl: "rakwebsocketclient_hasErrored".} =
  self.errored

proc getUri(self: RakWebSocketClient): string {.impl: "rakwebsocketclient_getUri".} =
  self.uri

proc getActiveSubProtocol(self: RakWebSocketClient): string {.impl: "rakwebsocketclient_getActiveSubProtocol".} =
  self.activeSubProtocol

proc setMaxFrameSize(self: RakWebSocketClient, size: uint32) {.impl: "rakwebsocketclient_setMaxFrameSize".} =
  self.maxFrameSize = size

proc setOnMessageReceivedHandler(self: RakWebSocketClient, handler: proc (a0: RakWebSocketDataFrame) {.closure, raises: [].}) {.impl: "rakwebsocketclient_setOnMessageReceivedHandler".} =
  self.onMessage = handler

proc setOnCloseHandler(self: RakWebSocketClient, handler: proc (a0: CloseStatusCode, a1: string) {.closure, raises: [].}) {.impl: "rakwebsocketclient_setOnCloseHandler".} =
  self.onClose = handler

proc setOnConnectedHandler(self: RakWebSocketClient, handler: proc (a0: string) {.closure, raises: [].}) {.impl: "rakwebsocketclient_setOnConnectedHandler".} =
  self.onConnected = handler

proc tick(self: RakWebSocketClient) {.impl: "rakwebsocketclient_tick".} =
  let self {.cursor.} = self
  let unassigned = rakUnassignedSystemAddress()
  var current = self.proxy.nextCompletedConnectionAttempt()
  while current != unassigned:
    self.state = 3
    self.address = current
    current = self.proxy.nextCompletedConnectionAttempt()
  current = self.proxy.nextFailedConnectionAttempt()
  while current != unassigned:
    self.fail("Failed to establish TCP connection", CloseStatusCode(0x3f3))
    current = self.proxy.nextFailedConnectionAttempt()
  current = self.proxy.nextLostConnection()
  while current != unassigned:
    self.fail("Lost connection to remote endpoint", CloseStatusCode(4999))
    current = self.proxy.nextLostConnection()
  case self.state
  of 1:
    if not self.processPacket(proc (stream: var RakBitStream) {.closure, raises: [].} = self.processClosingFrames(stream)):
      self.proxy.close(self.address)
      if self.onClose != nil:
        self.onClose(CloseStatusCode(int32(self.closeCode)), self.closeReason)
      self.reset()
  of 3:
    self.createWebSocketKey()
    var protocols = ""
    if self.subProtocols.len != 0:
      for i in 0 ..< self.subProtocols.len:
        protocols.add(self.subProtocols[i])
        if uint32(i) < uint32(self.subProtocols.len) - 1:
          protocols.add(", ")
        else:
          protocols = "Sec-WebSocket-Protocol: " & protocols & "\r\n"
    self.request = Util.format("GET /%s HTTP/1.1\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nHost: %s\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Key: %s\r\n%s\r\n",
      [fmtArg(self.path), fmtArg(self.authority), fmtArg(self.key), fmtArg(protocols)])
    self.readStream.reset()
    self.proxy.send(cstring(self.request), uint32(self.request.len), self.address)
    self.timer.start = systemClockNowNs()
    self.timer.timeoutSeconds = 5
    self.timer.flag14 = false
    self.timer.flag1 = false
    self.state = 4
  of 4:
    discard self.processPacket(proc (stream: var RakBitStream) {.closure, raises: [].} = self.processOpenHandshakePackets(stream))
    if self.state == 4:
      let elapsed = systemClockNowNs() -% self.timer.start
      let limit = self.timer.timeoutSeconds *% 1_000_000_000
      if limit < elapsed:
        self.fail("Timed out waiting for Open Handshake response.", CloseStatusCode(0x1386))
  of 5:
    discard self.processPacket(proc (stream: var RakBitStream) {.closure, raises: [].} = self.processDataFrames(stream))
  else:
    discard

proc fail(self: RakWebSocketClient, reason: string, code: CloseStatusCode) {.impl: "rakwebsocketclient_fail".} =
  if self.state != 1:
    self.closeReason = reason
    self.errored = true
    self.close(code)

proc processPacket(self: RakWebSocketClient, handler: proc (a0: var RakBitStream) {.closure, raises: [].}): bool {.impl: "rakwebsocketclient_processPacket".} =
  if self.readStream.numberOfBitsUsed == self.readStream.readOffset:
    self.readStream.reset()
  var handled = false
  var finished = false
  while true:
    var last = finished
    while true:
      last = finished
      if last:
        return handled
      if self.proxy.packetsAvailable():
        let packet = self.proxy.nextPacket()
        if packet.systemAddress == self.address:
          self.readStream.writeAlignedBytes(cast[ptr uint8](packet.data), packet.length)
        self.proxy.deallocatePacket(packet)
      finished = true
      if self.readStream.numberOfBitsUsed != self.readStream.readOffset:
        break
    if handler == nil:
      raiseAssert("std::bad_function_call")
    let before = self.state
    handler(self.readStream)
    if self.state != before:
      last = true
    handled = true
    finished = last

proc createWebSocketKey(self: RakWebSocketClient) {.impl: "rakwebsocketclient_createWebSocketKey".} =
  var first = self.random.genrand_int32()
  var second = self.random.genrand_int32()
  var raw = newString(8)
  copyMem(addr raw[0], addr first, 4)
  copyMem(addr raw[4], addr second, 4)
  self.key = Util.stringTrim(Util.base64_encode(cast[ptr uint8](cstring(raw)), uint32(raw.len), true))

proc processDataFrames(self: RakWebSocketClient, stream: var RakBitStream) {.impl: "rakwebsocketclient_processDataFrames".} =
  let frame = self.parser.readFrame(stream)
  if frame != nil and frame.getParseState() == 5:
    case frame.getHeader().getOpCode()
    of 1:
      discard frame.getPayloadAsString()
      if self.onMessage != nil:
        self.onMessage(frame)
    of 2:
      if self.onMessage != nil:
        self.onMessage(frame)
    of 8:
      self.closeReason = frame.getPayloadAsString()
      self.close(CloseStatusCode(int32(frame.getCloseCode())))
    of 9:
      discard frame.getPayloadAsString()
      let payload = frame.getPayload()
      discard self.sendControlFrame(cast[ptr uint8](payload.data), uint64((payload.numberOfBitsUsed + 7) shr 3), OpCode(10))
    else:
      discard

proc sendPongFrame(self: RakWebSocketClient, frame: RakWebSocketDataFrame): bool {.impl: "rakwebsocketclient_sendPongFrame".} =
  let payload = frame.getPayload()
  self.sendControlFrame(cast[ptr uint8](payload.data), uint64((payload.numberOfBitsUsed + 7) shr 3), OpCode(10))

proc invokeOnMessageHandler(self: RakWebSocketClient, frame: RakWebSocketDataFrame) {.impl: "rakwebsocketclient_invokeOnMessageHandler".} =
  if self.onMessage != nil:
    self.onMessage(frame)

proc processOpenHandshakePackets(self: RakWebSocketClient, stream: var RakBitStream) {.impl: "rakwebsocketclient_processOpenHandshakePackets".} =
  if self.headers.state != 7:
    self.subProcessHttpResponse(stream)
  if self.headers.state == 7 and self.state != 1:
    self.state = 5
    if self.onConnected != nil:
      self.onConnected(self.activeSubProtocol)

proc subProcessHttpResponse(self: RakWebSocketClient, stream: var RakBitStream) {.impl: "rakwebsocketclient_subProcessHttpResponse".} =
  let parsed = wsHeadersParse(self.headers, stream)
  if parsed == 1:
    self.statusCode = wsHeadersStatusCode(self.headers)
    if self.statusCode.len == 0:
      self.fail("Failed to retrieve status code from Http Response.", CloseStatusCode(0x3ea))
    elif self.statusCode == "101":
      self.subProcessHttpResponse(stream)
    elif self.statusCode == "400":
      self.fail(Util.format("HTTP Error Code: [%s] Opening Handshake request was rejected, check formatting.\r\n%s",
        [fmtArg(self.statusCode), fmtArg(self.request)]), CloseStatusCode(0x3ea))
    else:
      self.fail(Util.format("HTTP Error Code: %s", [fmtArg(self.statusCode)]), CloseStatusCode(0x3ea))
  elif parsed == 7:
    self.validateFields()
  elif parsed == 8:
    self.fail("Unknown error occurred while processing HTTP headers.", CloseStatusCode(0x3ea))

proc invokeOnConnectedHandler(self: RakWebSocketClient) {.impl: "rakwebsocketclient_invokeOnConnectedHandler".} =
  if self.onConnected != nil:
    self.onConnected(self.activeSubProtocol)

proc validateFields(self: RakWebSocketClient) {.impl: "rakwebsocketclient_validateFields".} =
  var salted = self.key
  salted.add("258EAFA5-E914-47DA-95CA-C5AB0DC85B11")
  var sha: CSHA1
  construct(sha)
  sha.Reset()
  sha.Update(cast[ptr uint8](cstring(salted)), uint32(salted.len))
  sha.Final()
  var digest: array[20, uint8]
  copyMem(addr digest[0], sha.GetHash(), 20)
  let accept = Util.stringTrim(Util.base64_encode(addr digest[0], 0x14, true))
  var value = ""
  if not wsHeadersGet(self.headers, "upgrade", value) or value != "websocket":
    self.fail("Error processing headers: upgrade header not found or didn't contain 'websocket' value.", CloseStatusCode(0x3ea))
  else:
    value = ""
    if not wsHeadersGet(self.headers, "connection", value) or value != "Upgrade":
      self.fail("Error processing headers: connection header not found or didn't contain 'Upgrade' value.", CloseStatusCode(0x3ea))
    else:
      value = ""
      if not wsHeadersGet(self.headers, "sec-websocket-accept", value) or value != accept:
        self.fail("Error processing headers: connection header not found or didn't contain correct encoded key value.", CloseStatusCode(0x3ea))
      else:
        value = ""
        if wsHeadersGet(self.headers, "sec-websocket-extensions", value):
          self.fail("Error processing headers: response contained extensions header but implementation doesn't support extensions.", CloseStatusCode(0x3f0))
        else:
          value = ""
          let hasProtocol = wsHeadersGet(self.headers, "sec-websocket-protocol", value)
          if not hasProtocol:
            if self.subProtocols.len != 0:
              self.fail("Error processing headers: Sub protocol(s) requested but server doesn't support it.", CloseStatusCode(0x3f0))
          elif self.subProtocols.len == 0:
            self.fail("Error processing headers: response contained sub protocol header but sub protocols weren't requested.", CloseStatusCode(0x3f0))
          elif value in self.subProtocols:
            self.activeSubProtocol = value
          else:
            self.fail("Error processing headers: Sub protocol(s) response was not of any requested.", CloseStatusCode(0x3ea))
  destruct(sha)

proc sendCloseFrame(self: RakWebSocketClient, code: CloseStatusCode, reason: string): bool {.impl: "rakwebsocketclient_sendCloseFrame".} =
  var body = newString(2)
  var short = uint16(int32(code) and 0xffff)
  copyMem(addr body[0], addr short, 2)
  body.add(reason)
  self.sendControlFrame(cast[ptr uint8](cstring(body)), uint64(body.len), OpCode(8))

proc processClosingFrames(self: RakWebSocketClient, stream: var RakBitStream) {.impl: "rakwebsocketclient_processClosingFrames".} =
  stream.readOffset = stream.numberOfBitsUsed

proc sendDataFrame(self: RakWebSocketClient, data: ptr uint8, size: uint32, opCode: OpCode, fin: bool): bool {.impl: "rakwebsocketclient_sendDataFrame".} =
  self.transmitFrame(data, size, opCode, fin)
  true

proc sendNonControlFrame(self: RakWebSocketClient, data: ptr uint8, size: uint64, opCode: OpCode): bool {.impl: "rakwebsocketclient_sendNonControlFrame".} =
  if size != 0:
    var remaining = size
    var current = data
    var currentOp = opCode
    var limit = self.maxFrameSize
    while true:
      let before = remaining
      if (before shr 32) == 0 and uint32(before) <= limit:
        self.transmitFrame(current, uint32(before), currentOp, true)
        break
      self.transmitFrame(current, limit, currentOp, false)
      limit = self.maxFrameSize
      remaining = before - uint64(limit)
      current = cast[ptr uint8](cast[uint](current) + uint(limit))
      currentOp = OpCode(0)
      if before == uint64(limit):
        break
  true

proc sendControlFrame(self: RakWebSocketClient, data: ptr uint8, size: uint64, opCode: OpCode): bool {.impl: "rakwebsocketclient_sendControlFrame".} =
  if (size shr 32) == 0:
    self.transmitFrame(data, uint32(size), opCode, true)
    return true
  self.fail("Frame Error (send): size of the payload exceeds the supported 32-bit max and control frames can't be fragmented.", CloseStatusCode(0x3f1))
  false

proc sendPingFrame(self: RakWebSocketClient, data: string): bool {.impl: "rakwebsocketclient_sendPingFrame".} =
  self.sendControlFrame(cast[ptr uint8](cstring(data)), uint64(data.len), OpCode(9))
