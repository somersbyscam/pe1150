import api
import std/strutils

proc destruct(self: var ThirdPartyServerRepository) {.impl: "thirdpartyserverrepository_destruct".} =
  self.servers = @[]

proc construct(self: var ThirdPartyServerRepository) {.impl: "thirdpartyserverrepository_construct".} =
  self.fetched = false
  self.unk28 = nil
  self.unk2c = nil
  self.servers = @[]

proc setup(self: var ThirdPartyServerRepository, eventing: MinecraftEventing, userManager: pointer) {.impl: "thirdpartyserverrepository_setup".} =
  discard

proc update(self: var ThirdPartyServerRepository) {.impl: "thirdpartyserverrepository_update".} =
  discard

proc fetch(self: var ThirdPartyServerRepository, callback: proc (a0: seq[ThirdPartyServer]) {.closure, raises: [].}) {.impl: "thirdpartyserverrepository_fetch".} =
  if not self.fetched:
    self.fetched = true

proc processSearchResponse(self: var ThirdPartyServerRepository, response: SearchResponse, callback: proc (a0: seq[ThirdPartyServer]) {.closure, raises: [].}) {.impl: "thirdpartyserverrepository_processSearchResponse".} =
  discard

proc processItemResponse(self: var ThirdPartyServerRepository, response: HydrateResponse) {.impl: "thirdpartyserverrepository_processItemResponse".} =
  discard

proc findThirdPartyInfo(self: ThirdPartyServerRepository, creatorId: string): ThirdPartyInfo {.impl: "thirdpartyserverrepository_findThirdPartyInfo".} =
  for info in self.registered.values:
    if info.isEligible(creatorId):
      return info

proc injectTestServer(self: var ThirdPartyServerRepository, url: string, port: uint16, a2: string, a3: bool): bool {.impl: "thirdpartyserverrepository_injectTestServer".} =
  if port == 0 or url.len == 0 or a2.len == 0:
    return false
  var server: ThirdPartyServer
  construct(server)
  server.url = url
  server.port = port
  server.creatorId = a2
  server.xblRequired = a3
  server.whitelistUrl = "*" & url
  if a2 notin self.registered:
    self.registered[a2] = server.getConnectionInfo()
  self.servers.add(server)
  true

proc isThirdPartyRegistered(self: var ThirdPartyServerRepository, creatorId: string): bool {.impl: "thirdpartyserverrepository_isThirdPartyRegistered".} =
  for info in self.registered.values:
    if info.creatorId == creatorId:
      return true
  false
