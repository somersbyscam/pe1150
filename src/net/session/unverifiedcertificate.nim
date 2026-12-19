import api
import game/components/componentstypes
import core/util/jsontext

proc construct(self: UnverifiedCertificate, rawToken: WebToken, parent: UnverifiedCertificate) {.impl: "unverifiedcertificate_construct".} =
  self.rawToken = newWebToken(rawToken)
  self.parentUnverified = parent

proc construct(self: UnverifiedCertificate, other: UnverifiedCertificate) {.impl: "unverifiedcertificate_constructV2".} =
  self.rawToken = newWebToken(other.rawToken)
  self.parentUnverified = other.parentUnverified
  other.parentUnverified = nil

proc construct2(self: UnverifiedCertificate, other: UnverifiedCertificate) {.impl: "unverifiedcertificate_construct2".} =
  self.rawToken = newWebToken(other.rawToken)
  if other.parentUnverified == nil:
    self.parentUnverified = nil
  else:
    let parent = UnverifiedCertificate()
    parent.construct2(other.parentUnverified)
    self.parentUnverified = parent

proc fromString(T: typedesc[UnverifiedCertificate], data: string): UnverifiedCertificate {.impl: "unverifiedcertificate_fromString".} =
  var root = jsonNull()
  # a real chain has three links, each link is another level of recursion below
  if jsonParse(data, root, true) and root["chain"].isArray and root["chain"].size <= 16:
    var head: UnverifiedCertificate = nil
    for item in root["chain"]:
      if item.isString:
        let token = newWebToken(item.asString(""))
        let node = UnverifiedCertificate()
        node.construct(token, head)
        head = node
    if head != nil:
      result = UnverifiedCertificate()
      result.construct2(head)
      return
  result = UnverifiedCertificate()
  result.rawToken = newWebToken(newWebToken(""))
  result.parentUnverified = nil

proc toString(self: UnverifiedCertificate): string {.impl: "unverifiedcertificate_toString".} =
  var root = jsonNull()
  assign(mget(root, "chain"), newJsonArray())
  self.addToChain(mget(root, "chain"))
  jsonWriteFast(root)

proc addToChain(self: UnverifiedCertificate, chain: var JsonValue) {.impl: "unverifiedcertificate_addToChain".} =
  if self.parentUnverified != nil:
    self.parentUnverified.addToChain(chain)
  chain.append(toJson(self.rawToken.toString()))

proc addToEnd(self: UnverifiedCertificate, certificate: UnverifiedCertificate) {.impl: "unverifiedcertificate_addToEnd".} =
  var last = self
  while last.parentUnverified != nil:
    last = last.parentUnverified
  let unverified = UnverifiedCertificate()
  unverified.construct2(certificate)
  last.parentUnverified = unverified

proc verify(self: UnverifiedCertificate, trustedKeys: seq[string]): Certificate {.impl: "unverifiedcertificate_verify".} =
  var keys = trustedKeys
  var ok = self.rawToken.verify(keys)
  var parentCert: Certificate = nil
  if self.parentUnverified != nil:
    parentCert = self.parentUnverified.verify(keys)
    if parentCert != nil and (not ok and parentCert.isCertificateAuthority()):
      keys.add parentCert.getIdentityPublicKey()
      ok = self.rawToken.verify(keys)
  if not ok:
    return nil
  let copy = UnverifiedCertificate()
  copy.construct2(self)
  result = Certificate()
  result.unverified = copy
  result.parent = parentCert
  result.valid = false

proc getIdentityPublicKey(self: UnverifiedCertificate): string {.impl: "unverifiedcertificate_getIdentityPublicKey".} =
  self.rawToken.dataInfo.get("identityPublicKey", toJson("")).asString("")
