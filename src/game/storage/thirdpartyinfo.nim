import api
import std/strutils

proc urlMatchesWhitelist(url: string, whitelist: string): bool =
  let found = url.rfind(whitelist)
  let at =
    if whitelist.len == 0: url.len
    else: found
  at == url.len - whitelist.len

proc destruct(self: var ThirdPartyInfo) {.impl: "thirdpartyinfo_destruct".} =
  discard

proc construct(self: var ThirdPartyInfo, other: ThirdPartyInfo) {.impl: "thirdpartyinfo_construct".} =
  self = other

proc construct(self: var ThirdPartyInfo) {.impl: "thirdpartyinfo_constructV2".} =
  self.unk0 = ""
  self.creatorId = ""
  self.whitelistUrl = ""
  self.xblRequired = false

proc construct(self: var ThirdPartyInfo, creatorId: string, whitelistUrl: string, xblRequired: bool) {.impl: "thirdpartyinfo_constructV3".} =
  self.unk0 = ""
  self.creatorId = creatorId
  self.whitelistUrl = whitelistUrl
  self.xblRequired = xblRequired

proc getCreatorId(self: ThirdPartyInfo): string {.impl: "thirdpartyinfo_getCreatorId".} =
  self.creatorId

proc getWhitelistUrl(self: ThirdPartyInfo): string {.impl: "thirdpartyinfo_getWhitelistUrl".} =
  self.whitelistUrl

proc isXblRequired(self: ThirdPartyInfo): bool {.impl: "thirdpartyinfo_isXblRequired".} =
  self.xblRequired

proc isEligible(self: ThirdPartyInfo): bool {.impl: "thirdpartyinfo_isEligible".} =
  urlMatchesWhitelist(self.unk0, self.whitelistUrl)

proc isEligible(self: ThirdPartyInfo, url: string): bool {.impl: "thirdpartyinfo_isEligibleV2".} =
  urlMatchesWhitelist(url, self.whitelistUrl)

proc isValid(self: ThirdPartyInfo): bool {.impl: "thirdpartyinfo_isValid".} =
  self.creatorId.len != 0 and self.whitelistUrl.len != 0

proc setUrl(self: var ThirdPartyInfo, url: string) {.impl: "thirdpartyinfo_setUrl".} =
  self.unk0 = url

proc getUrl(self: ThirdPartyInfo): string {.impl: "thirdpartyinfo_getUrl".} =
  self.unk0
