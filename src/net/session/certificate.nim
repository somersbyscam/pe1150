import api
import game/components/componentstypes

proc isCertificateAuthority(self: Certificate): bool {.impl: "certificate_isCertificateAuthority".} =
  self.unverified.rawToken.dataInfo.get("certificateAuthority", toJson(false)).asBool(false)

proc getIdentityPublicKey(self: Certificate): string {.impl: "certificate_getIdentityPublicKey".} =
  self.unverified.rawToken.dataInfo.get("identityPublicKey", toJson("")).asString("")

proc addAuthorityToCertificate(T: typedesc[Certificate], a0: PrivateKeyManager, a1: int64, a2: int64, a3: string, a4: Certificate): Certificate {.impl: "certificate_addAuthorityToCertificate".} =
  let token = Certificate.createWebToken(a0, a1, a2, a3, true, nil)
  let unverified = UnverifiedCertificate()
  unverified.construct(token, nil)
  let certificate = Certificate(unverified: unverified, parent: nil, valid: false)
  if a4 == nil:
    return certificate
  a4.addToEnd(certificate)
  a4

proc createWebToken(T: typedesc[Certificate], a0: PrivateKeyManager, a1: int64, a2: int64, a3: string, a4: bool, a5: ptr JsonValue): WebToken {.impl: "certificate_createWebToken".} =
  var json = jsonNull()
  assign(json.mget("identityPublicKey"), toJson(a3))
  assign(json.mget("nbf"), toJson(a1))
  assign(json.mget("exp"), toJson(a2))
  if a4:
    assign(json.mget("certificateAuthority"), toJson(true))
  if a5 != nil:
    for name, value in jsonMembers(a5[]):
      assign(json.mget("extraData").mget(name), value)
  WebToken.createFromData(json, a0)

proc addToEnd(self: Certificate, certificate: Certificate) {.impl: "certificate_addToEnd".} =
  var last = self.unverified
  while last.parentUnverified != nil:
    last = last.parentUnverified
  let unverified = UnverifiedCertificate()
  unverified.construct2(certificate.unverified)
  last.parentUnverified = unverified
  if self.parent == nil:
    let parent = Certificate()
    parent.construct2(certificate)
    self.parent = parent
  else:
    self.parent.addToEnd(certificate)

proc createWrappedCertificate(T: typedesc[Certificate], a0: PrivateKeyManager, a1: int64, a2: int64, a3: string, a4: bool, a5: ptr JsonValue, a6: Certificate): Certificate {.impl: "certificate_createWrappedCertificate".} =
  let token = Certificate.createWebToken(a0, a1, a2, a3, a4, a5)
  var parentUnverified: UnverifiedCertificate = nil
  if a6 != nil:
    parentUnverified = UnverifiedCertificate()
    parentUnverified.construct2(a6.unverified)
  let unverified = UnverifiedCertificate()
  unverified.construct(token, parentUnverified)
  Certificate(unverified: unverified, parent: a6, valid: false)

proc construct(self: Certificate, other: Certificate) {.impl: "certificate_construct".} =
  let unverified = UnverifiedCertificate()
  unverified.construct(other.unverified)
  self.unverified = unverified
  self.parent = other.parent
  other.parent = nil
  self.valid = other.valid

proc construct2(self: Certificate, other: Certificate) {.impl: "certificate_construct2".} =
  let unverified = UnverifiedCertificate()
  unverified.construct2(other.unverified)
  self.unverified = unverified
  if other.parent == nil:
    self.parent = nil
  else:
    let parent = Certificate()
    parent.construct2(other.parent)
    self.parent = parent
  self.valid = other.valid

proc construct(self: Certificate, unverified: UnverifiedCertificate, parent: Certificate) {.impl: "certificate_constructV2".} =
  let copy = UnverifiedCertificate()
  copy.construct2(unverified)
  self.unverified = copy
  self.parent = parent
  self.valid = false

proc toString(self: Certificate): string {.impl: "certificate_toString".} =
  self.unverified.toString()

proc validate(self: Certificate, time: int64): bool {.impl: "certificate_validate".} =
  if self.parent == nil:
    self.valid = true
  else:
    let parentValid = self.parent.validate(time)
    self.valid = parentValid
    if not parentValid:
      return false
  let notBefore = self.getNotBeforeDate()
  let expiration = self.getExpirationDate()
  self.valid = 0 < notBefore and notBefore <= time and 0 < expiration and notBefore <= expiration and time <= expiration
  if not self.valid:
    return false
  self.valid = self.getIdentityPublicKey() == self.unverified.getIdentityPublicKey()
  self.valid

proc getNotBeforeDate(self: Certificate): int64 {.impl: "certificate_getNotBeforeDate".} =
  self.unverified.rawToken.dataInfo.get("nbf", toJson(0'i32)).asInt64(0)

proc getExpirationDate(self: Certificate): int64 {.impl: "certificate_getExpirationDate".} =
  self.unverified.rawToken.dataInfo.get("exp", toJson(0'i32)).asInt64(0)

proc getData(self: Certificate, key: string, default: JsonValue): JsonValue {.impl: "certificate_getData".} =
  self.unverified.rawToken.dataInfo.get(key, default)

proc getExtraData(self: Certificate, key: string, default: JsonValue): JsonValue {.impl: "certificate_getExtraData".} =
  let extra = self.unverified.rawToken.dataInfo.get("extraData", jsonNull())
  if not extra.isNull:
    return extra.get(key, default)
  default

proc getParentCertificate(self: Certificate): Certificate {.impl: "certificate_getParentCertificate".} =
  self.parent

proc getRootParentCertificate(self: Certificate): Certificate {.impl: "certificate_getRootParentCertificate".} =
  result = self
  while result.parent != nil:
    result = result.parent

proc isValid(self: Certificate): bool {.impl: "certificate_isValid".} =
  self.valid

proc getSignerPublicKey(self: Certificate): string {.impl: "certificate_getSignerPublicKey".} =
  self.unverified.rawToken.getSignerPublicKey()
