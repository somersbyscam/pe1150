import api

proc destruct(self: var ThirdPartyServer) {.impl: "thirdpartyserver_destruct".} =
  discard

proc construct(self: var ThirdPartyServer, other: ThirdPartyServer) {.impl: "thirdpartyserver_construct".} =
  self = other

proc construct(self: var ThirdPartyServer) {.impl: "thirdpartyserver_constructV2".} =
  self.productId = ""
  self.creatorId = ""
  self.url = ""
  self.port = 0
  self.whitelistUrl = ""
  self.isReady = false
  self.imagePath = ""

proc getDescription(self: ThirdPartyServer): string {.impl: "thirdpartyserver_getDescription".} =
  let language = I18n.getCurrentLanguage().getFullLanguageCode()
  if language in self.descriptions:
    return self.descriptions.getOrDefault(language)
  self.descriptions.getOrDefault("en_US")

proc getTitle(self: ThirdPartyServer): string {.impl: "thirdpartyserver_getTitle".} =
  let language = I18n.getCurrentLanguage().getFullLanguageCode()
  if language in self.titles:
    return self.titles.getOrDefault(language)
  self.titles.getOrDefault("en_US")

proc getProductId(self: ThirdPartyServer): string {.impl: "thirdpartyserver_getProductId".} =
  self.productId

proc getWhitelistUrl(self: ThirdPartyServer): string {.impl: "thirdpartyserver_getWhitelistUrl".} =
  self.whitelistUrl

proc getCreatorId(self: ThirdPartyServer): string {.impl: "thirdpartyserver_getCreatorId".} =
  self.creatorId

proc getImagePath(self: ThirdPartyServer): string {.impl: "thirdpartyserver_getImagePath".} =
  self.imagePath

proc getUrl(self: ThirdPartyServer): string {.impl: "thirdpartyserver_getUrl".} =
  self.url

proc getPort(self: ThirdPartyServer): uint16 {.impl: "thirdpartyserver_getPort".} =
  self.port

proc requireXBL(self: ThirdPartyServer): bool {.impl: "thirdpartyserver_requireXBL".} =
  self.xblRequired

proc ready(self: ThirdPartyServer): bool {.impl: "thirdpartyserver_ready".} =
  self.isReady

proc getConnectionInfo(self: ThirdPartyServer): ThirdPartyInfo {.impl: "thirdpartyserver_getConnectionInfo".} =
  ThirdPartyInfo(unk0: "", creatorId: self.creatorId, whitelistUrl: self.whitelistUrl,
    xblRequired: self.xblRequired)
