import api
import core/util/jsontext
import game/commands/commandstypes
import game/components/componentstypes

proc construct(self: AutomationAutomationClient, app: IMinecraftApp) {.impl: "automation_construct".} =
  let self {.cursor.} = self
  self.ws = newRakWebSocketClient(newRakTcpProxy())
  self.app = app
  self.queue.constructQueue()
  self.maxQueueSize = 100
  self.lastUri = ""
  self.serverClosed = false
  self.maxRetries = 0x14
  self.retryCount = 0
  self.retryTimer = 0'f32
  self.connecting = false
  self.session = nil
  self.keyExchangeId = ""
  self.requireEncryption = false
  self.serverRetryTime = cast[float32](0x41f00000'u32)
  self.ws.setOnMessageReceivedHandler(proc (frame: RakWebSocketDataFrame) {.closure, raises: [].} =
    self.handleIncomingMessage(frame))
  self.ws.setOnCloseHandler(proc (code: CloseStatusCode, reason: string) {.closure, raises: [].} =
    self.handleOnClose(code, reason))
  self.ws.setOnConnectedHandler(proc (uri: string) {.closure, raises: [].} =
    self.handleOnConnected(uri))

proc handleIncomingMessage(self: AutomationAutomationClient, frame: RakWebSocketDataFrame) {.impl: "automation_handleIncomingMessage".} =
  if frame.getMessageType() != 1 and self.session == nil:
    return
  var root = jsonNull()
  var reader = initJsonReader(jsonFeaturesStrictMode())
  var text = frame.getPayloadAsString()
  if self.session != nil:
    text = self.session.decrypt(text)
  if not reader.parse(text, root, false):
    discard reader.getFormattedErrorMessages()
    return
  var header = initAutomationMessageHeader()
  if not mget(root, Automation.HeaderData).isObject():
    return
  if not AutomationMessageHeader.deserialize(mget(root, Automation.HeaderData), header).isSuccess():
    return
  if header.version != SharedConstants.AutomationProtocolVersion:
    self.send(AutomationResponse.requestError(header.requestId, mcVersionMismatch, I18n.get("commands.generic.protocol.mismatch")))
    return
  if not mget(root, Automation.BodyData).isObject():
    self.send(AutomationResponse.requestError(header.requestId, mcMalformedRequest, I18n.get("commands.generic.malformed.body")))
    return
  case header.purpose
  of ampCommandRequest:
    let origin = self.createCommandOrigin(header)

    let queued = size[AutomationQueuedCommand](self.queue)
    if queued < self.maxQueueSize:
      var body = mget(root, Automation.BodyData)
      push[AutomationQueuedCommand](self.queue, AutomationQueuedCommand(origin: origin, json: body))
    else:
      self.send(AutomationResponse.requestError(header.requestId, mcTooManyPendingRequests, I18n.get("commands.generic.too.many.requests")))
  of ampUnsubscribe:
    if not self.requireEncryption or self.session != nil:
      self.unsubscribeToEvent(mget(root, Automation.BodyData))
    else:
      self.errorEncryptionRequired(header.requestId)
  of ampSubscribe:
    if not self.requireEncryption or self.session != nil:
      self.subscribeToEvent(mget(root, Automation.BodyData))
    else:
      self.errorEncryptionRequired(header.requestId)
  else:
    self.send(AutomationResponse.requestError(header.requestId, mcMalformedRequest, I18n.get("commands.generic.malformed.type")))

proc handleOnClose(self: AutomationAutomationClient, code: CloseStatusCode, reason: string) {.impl: "automation_handleOnClose".} =
  self.serverClosed = int32(code) == 4999
  discard threadAtomicXchg8(addr self.connecting, 0)
  if self.session != nil:
    self.session.destruct()
  self.session = nil

proc handleOnConnected(self: AutomationAutomationClient, a0: string) {.impl: "automation_handleOnConnected".} =
  discard threadAtomicXchg8(addr self.connecting, 0)

proc onUri(self: AutomationAutomationClient, uri: ActivationUri) {.impl: "automation_onUri".} =
  if uri.arguments.contains("maxWSServerRetries"):
    var retries = 0'i32
    discard Util.toInt(uri.arguments.getOrDefault("maxWSServerRetries"), retries)
    var clamped = 0'i32
    if -1 < retries:
      clamped = retries
    self.maxRetries = if retries < 0x15: clamped else: 0x14
  if uri.arguments.contains("wsserver"):
    discard self.connect(uri.arguments.getOrDefault("wsserver"))

proc connect(self: AutomationAutomationClient, address: string): uint8 {.impl: "automation_connect".} =
  var protocols: seq[string] = @[]
  if self.session != nil:
    self.session.destruct()
  self.session = nil
  if self.requireEncryption:
    protocols.add(AutomationAutomationClient.encryptionProtocol)
  self.connect(address, protocols)

proc connect(self: AutomationAutomationClient, address: string, protocols: seq[string]): uint8 {.impl: "automation_connectV2".} =
  if threadAtomicCmpXchg8(addr self.connecting, 0, 1) != 0:
    return 2
  var target = Util.stringTrim(address)
  var found = -1
  for i in 0 .. target.len - 3:
    if target[i] == ':' and target[i + 1] == '/' and target[i + 2] == '/':
      found = i
      break
  if found == -1:
    target = "ws://" & target
  if not self.ws.isDisconnected():
    if self.ws.getUri() == target:
      discard threadAtomicXchg8(addr self.connecting, 0)
      return 3
    self.ws.close(true, false)
    self.retryTimer = 0'f32
    self.retryCount = 0
    self.lastUri = target
    return self.ws.connect(target)
  if self.lastUri == target:
    self.retryCount = self.retryCount + 1
  else:
    self.retryCount = 0
  self.retryTimer = 0'f32
  self.lastUri = target
  self.ws.connect(target, protocols)

proc disconnect(self: AutomationAutomationClient) {.impl: "automation_disconnect".} =
  self.ws.close(true, true)

proc isReady(self: AutomationAutomationClient): bool {.impl: "automation_isReady".} =
  self.ws.isReady()

proc isConnecting(self: AutomationAutomationClient): bool {.impl: "automation_isConnecting".} =
  self.connecting

proc send(self: AutomationAutomationClient, response: AutomationResponse) {.impl: "automation_send".} =
  if not self.ws.isReady():
    return
  let text = response.toString()
  if self.session == nil:
    discard self.ws.send(text)
    return
  if self.keyExchangeId.len != 0 and response.getRequestId() == self.keyExchangeId:

    self.keyExchangeId = ""
    discard self.ws.send(text)
    return
  let encrypted = self.session.encrypt(text)
  discard self.ws.sendBinary(cast[ptr uint8](cstring(encrypted)), uint64(encrypted.len))

proc encryptionEnabled(self: AutomationAutomationClient): bool {.impl: "automation_encryptionEnabled".} =
  self.session != nil

proc tick(self: AutomationAutomationClient) {.impl: "automation_tick".} =
  var item = AutomationQueuedCommand(origin: nil, json: jsonNull())
  if self.queue.pop(item):
    let commands = self.app.getMinecraft().getCommands()
    while true:
      var errorText = ""
      let requestId = item.origin.getRequestId()
      let origin = item.origin
      item.origin = nil
      let outcome = commands[].requestCommandExecution(origin, item.json, not self.connectionSafe(), errorText)
      if not outcome.isSuccess():
        self.send(AutomationResponse.requestError(requestId, outcome, errorText))
      if not self.queue.pop(item):
        break
  if self.ws.isDisconnected() and self.serverClosed and self.lastUri.len != 0 and self.retryCount < self.maxRetries:
    self.retryTimer = float32(self.app.getMinecraft().lastFrameDuration) + self.retryTimer
    if self.serverRetryTime <= self.retryTimer:
      discard self.connect(self.lastUri)
  self.ws.tick()

proc connectionSafe(self: AutomationAutomationClient): bool {.impl: "automation_connectionSafe".} =
  if self.requireEncryption:
    return self.session != nil
  true

proc subscribeToEvent(self: AutomationAutomationClient, json: JsonValue) {.impl: "automation_subscribeToEvent".} =
  let name = json["eventName"].asString(Util.EMPTY_STRING)
  if name.len != 0:
    self.subscribedEvents.incl(name)

proc errorEncryptionRequired(self: AutomationAutomationClient, requestId: string) {.impl: "automation_errorEncryptionRequired".} =
  self.send(AutomationResponse.requestError(requestId, mcEncryptionRequired, I18n.get("commands.generic.encryption.required")))

proc unsubscribeToEvent(self: AutomationAutomationClient, json: JsonValue) {.impl: "automation_unsubscribeToEvent".} =
  let name = json["eventName"].asString(Util.EMPTY_STRING)
  if name.len != 0:
    self.subscribedEvents.excl(name)

proc createCommandOrigin(self: AutomationAutomationClient, header: AutomationMessageHeader): CommandOrigin {.impl: "automation_createCommandOrigin".} =
  if not self.app.isDedicatedServer():
    let level = self.app.getMinecraft().getLevel()
    if level != nil:
      let player = level.getPrimaryLocalPlayer()
      if player != nil and (not self.requireEncryption or self.session != nil):
        return newAutomationPlayerCommandOrigin(header.requestId, player)
    return newClientAutomationCommandOrigin(header.requestId)
  newDedicatedServerCommandOrigin(header.requestId, self.app.getMinecraft())

proc isSubscribedtoEvent(self: AutomationAutomationClient, name: string): bool {.impl: "automation_isSubscribedtoEvent".} =
  name in self.subscribedEvents

proc setMaxQueueSize(self: AutomationAutomationClient, size: uint32) {.impl: "automation_setMaxQueueSize".} =
  self.maxQueueSize = size

proc setRequireEncryption(self: AutomationAutomationClient, value: bool) {.impl: "automation_setRequireEncryption".} =
  self.requireEncryption = value

proc setServerRetryTime(self: AutomationAutomationClient, seconds: float32) {.impl: "automation_setServerRetryTime".} =
  self.serverRetryTime = seconds

proc dhKeyExchange(self: AutomationAutomationClient, requestId: string, publicKey: string, salt: string, reply: var string): bool {.impl: "automation_dhKeyExchange".} =
  let own = newPrivateKeyManager(CryptoAsymmetricSystem(5))
  let peer = newKeyManager(publicKey, CryptoAsymmetricSystem(5))
  if peer.publicKey == "" or peer.asymmetric == nil or int32(peer.asymmetric.system) != int32(own.asymmetric.system):
    reply = I18n.get("commands.generic.encryption.badkey")
    return false
  let decoded = Util.base64_decode(salt)
  let secret = own.computeSecret(peer)
  let hash = CryptoHash.hash(CryptoHashHashType(2), decoded & secret)
  let created = newCryptoSymmetricSymmetric(CryptoSymmetricSystem(1), CryptoSymmetricOperationMode(2))
  let previous = self.session
  self.session = created
  if previous != nil:
    previous.destruct()
  if int32(decoded.len) != self.session.getBlockSize():
    reply = "commands.generic.encryption.badsalt"
  else:
    let keySize = uint32(self.session.getKeySize())
    let blockSize = uint32(self.session.getBlockSize())
    if uint32(hash.len) < min(keySize, blockSize):
      reply = I18n.get("commands.generic.encryption.badkey")
    else:
      let key = hash[0 ..< min(hash.len, int(self.session.getKeySize()))]
      let iv = hash[0 ..< min(hash.len, int(self.session.getBlockSize()))]
      self.session.init(key, iv)
      reply = own.getPublicKey()
      self.keyExchangeId = requestId
      return true
  let failed = self.session
  self.session = nil
  if failed != nil:
    failed.destruct()
  false

proc destruct(self: AutomationAutomationClient) {.impl: "automation_destruct".} =
  self.keyExchangeId = ""
  if self.session != nil:
    self.session.destruct()
  self.session = nil
  self.lastUri = ""
  self.subscribedEvents.clear()
  destruct[AutomationQueuedCommand](self.queue)
  self.ws.destruct()

proc MessagePurposeTypeToString(T: typedesc[Automation], purpose: AutomationMessagePurpose): string {.impl: "automation_MessagePurposeTypeToString".} =
  case purpose
  of ampCommandRequest: "commandRequest"
  of ampSubscribe: "subscribe"
  of ampUnsubscribe: "unsubscribe"
  of ampCommandResponse: "commandResponse"
  of ampError: "error"
  of ampEvent: "event"
  of ampInvalid: ""

proc MessagePurposeTypeFromString(T: typedesc[Automation], name: string): AutomationMessagePurpose {.impl: "automation_MessagePurposeTypeFromString".} =
  case name
  of "commandRequest": ampCommandRequest
  of "subscribe": ampSubscribe
  of "unsubscribe": ampUnsubscribe
  of "commandResponse": ampCommandResponse
  of "error": ampError
  of "event": ampEvent
  else: ampInvalid

proc construct(self: var AutomationMessageHeader) {.impl: "automation_constructV2".} =
  self.requestId = ""
  self.purpose = ampInvalid
  self.version = 0

proc construct(self: var AutomationMessageHeader, requestId: string, purpose: AutomationMessagePurpose, version: int32) {.impl: "automation_constructV3".} =
  self.requestId = requestId
  self.purpose = purpose
  self.version = version

proc serialize(self: AutomationMessageHeader): JsonValue {.impl: "automation_serialize".} =
  result = jsonNull()
  result.mget(Automation.RequestId) = toJson(self.requestId)
  result.mget(Automation.MsgPurpose) = toJson(Automation.MessagePurposeTypeToString(self.purpose))
  result.mget(Automation.VersionData) = toJson(self.version)

proc deserialize(T: typedesc[AutomationMessageHeader], json: var JsonValue, header: var AutomationMessageHeader): MCRESULT {.impl: "automation_deserialize".} =
  if not json.mget(Automation.RequestId).isString():
    return mcMalformedRequest
  header.requestId = json.mget(Automation.RequestId).asString("")
  if not json.mget(Automation.MsgPurpose).isString():
    return mcMalformedRequest
  header.purpose = Automation.MessagePurposeTypeFromString(json.mget(Automation.MsgPurpose).asString(""))
  if not json.mget(Automation.VersionData).isIntegral():
    return mcMalformedRequest
  header.version = json.mget(Automation.VersionData).asInt(0)
  mcSuccess

proc construct(self: var AutomationResponse, message: string) {.impl: "automation_constructV4".} =
  self.message = message

proc toString(self: AutomationResponse): string {.impl: "automation_toString".} =
  self.message

proc responseRoot(requestId: string, purpose: AutomationMessagePurpose): JsonValue =
  result = jsonNull()
  let header = initAutomationMessageHeader(requestId, purpose, SharedConstants.AutomationProtocolVersion)
  assign(mget(result, Automation.Header), header.serialize())

proc requestError(T: typedesc[AutomationResponse], requestId: string, res: MCRESULT, message: string): AutomationResponse {.impl: "automation_requestError".} =
  var root = responseRoot(requestId, ampError)
  var body = jsonNull()
  assign(mget(body, Automation.StatusCode), toJson(res.getFullCode()))
  assign(mget(body, Automation.StatusMsg), toJson(message))
  assign(mget(root, Automation.Body), body)
  initAutomationResponse(jsonWriteFast(root))

proc slashCommand(T: typedesc[AutomationResponse], requestId: string, json: JsonValue): AutomationResponse {.impl: "automation_slashCommand".} =
  var root = responseRoot(requestId, ampCommandResponse)
  assign(mget(root, Automation.Body), json)
  initAutomationResponse(jsonWriteFast(root))

proc slashCommandInitiated(T: typedesc[AutomationResponse], requestId: string): AutomationResponse {.impl: "automation_slashCommandInitiated".} =
  var root = responseRoot(requestId, ampCommandResponse)
  var body = jsonNull()
  assign(mget(body, Automation.StatusCode), toJson(mcCommandRequestInitiated.getFullCode()))
  assign(mget(root, Automation.Body), body)
  initAutomationResponse(jsonWriteFast(root))

proc createEvent(T: typedesc[AutomationResponse], name: string, a1: JsonValue, a2: JsonValue): AutomationResponse {.impl: "automation_createEvent".} =
  var root = responseRoot(Util.EMPTY_GUID, ampEvent)
  var body = jsonNull()
  assign(mget(body, "eventName"), toJson(name))
  assign(mget(body, "properties"), a1)
  assign(mget(body, "measurements"), a2)
  assign(mget(root, Automation.Body), body)
  initAutomationResponse(jsonWriteFast(root))

proc getRequestId(self: AutomationResponse): string {.impl: "automation_getRequestId".} =
  var root = jsonNull()
  discard jsonParse(self.message, root, true)
  if not root.isNull:
    var headerJson = mget(root, Automation.Header)
    if not headerJson.isNull:
      var header = initAutomationMessageHeader()
      if AutomationMessageHeader.deserialize(headerJson, header) == mcSuccess:
        return header.requestId
  ""
