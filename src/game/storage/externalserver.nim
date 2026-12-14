import api

proc destruct(self: var ExternalServer) {.impl: "externalserver_destruct".} =
  self.address = ""
  self.version = ""
  self.title = ""
  self.name = ""

  self.ipFuture = nil

proc construct(self: var ExternalServer, other: ExternalServer) {.impl: "externalserver_construct".} =
  self = other

proc construct(self: var ExternalServer) {.impl: "externalserver_constructV2".} =
  self.id = -1
  self.port = 0
  self.protocol = 0
  self.players = 0
  self.maxPlayers = 0
  self.name = ""
  self.title = ""
  self.version = ""
  self.address = ""

proc construct(self: var ExternalServer, id: int32, name: string, address: string, port: int32) {.impl: "externalserver_constructV3".} =
  self.id = id
  self.port = port
  self.protocol = 0
  self.players = 0
  self.maxPlayers = 0
  self.name = name
  self.title = ""
  self.version = ""
  self.address = address
  self.resolve()

proc resolve(self: var ExternalServer) {.impl: "externalserver_resolve".} =
  let server = addr self

  self.ipFuture = stdAsync[string](proc (): string {.closure, raises: [].} =
    if Util.isValidIP(server.address, true, true):
      return server.address
    var entries: seq[LibcAddrInfo]
    if libcGetaddrinfo(server.address, entries) != 0:
      return Util.EMPTY_STRING
    var found = ""
    for entry in entries.mitems:
      var id: NetworkIdentifier
      if entry.family == 10:
        id.construct5(addr entry.address[0])
      else:
        id.construct4(addr entry.address[0])
      found = id.getAddress()
    found)

proc getIP(self: ExternalServer): string {.impl: "externalserver_getIP".} =
  if waitFor[string](self.ipFuture, 1000000) == 1:
    return Util.EMPTY_STRING
  getResult[string](self.ipFuture).value

proc getId(self: ExternalServer): int32 {.impl: "externalserver_getId".} =
  self.id

proc getProtocol(self: ExternalServer): int32 {.impl: "externalserver_getProtocol".} =
  self.protocol

proc setProtocol(self: var ExternalServer, value: int32) {.impl: "externalserver_setProtocol".} =
  self.protocol = value

proc getPlayers(self: ExternalServer): int32 {.impl: "externalserver_getPlayers".} =
  self.players

proc setPlayers(self: var ExternalServer, value: int32) {.impl: "externalserver_setPlayers".} =
  self.players = value

proc getMaxPlayers(self: ExternalServer): int32 {.impl: "externalserver_getMaxPlayers".} =
  self.maxPlayers

proc setMaxPlayers(self: var ExternalServer, value: int32) {.impl: "externalserver_setMaxPlayers".} =
  self.maxPlayers = value

proc getPort(self: ExternalServer): int32 {.impl: "externalserver_getPort".} =
  self.port

proc setPort(self: var ExternalServer, value: int32) {.impl: "externalserver_setPort".} =
  self.port = value

proc getName(self: ExternalServer): string {.impl: "externalserver_getName".} =
  self.name

proc setName(self: var ExternalServer, value: string) {.impl: "externalserver_setName".} =
  self.name = value

proc getTitle(self: ExternalServer): string {.impl: "externalserver_getTitle".} =
  self.title

proc setTitle(self: var ExternalServer, value: string) {.impl: "externalserver_setTitle".} =
  self.title = value

proc getVersion(self: ExternalServer): string {.impl: "externalserver_getVersion".} =
  self.version

proc setVersion(self: var ExternalServer, value: string) {.impl: "externalserver_setVersion".} =
  self.version = value

proc getAddress(self: ExternalServer): string {.impl: "externalserver_getAddress".} =
  self.address

proc setAddress(self: var ExternalServer, value: string) {.impl: "externalserver_setAddress".} =
  self.address = value
