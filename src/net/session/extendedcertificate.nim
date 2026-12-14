import api
import game/components/componentstypes

proc getIdentity(T: typedesc[ExtendedCertificate], cert: Certificate): MceUUID {.impl: "extendedcertificate_getIdentity".} =
  MceUUID.fromString(cert.getExtraData("identity", toJson("")).asString(""))

proc createIdentityCertificate(T: typedesc[ExtendedCertificate], key: PrivateKeyManager, notBefore: int64, expiration: int64, uuid: MceUUID, name: string, a5: string, extra: ptr JsonValue): Certificate {.impl: "extendedcertificate_createIdentityCertificate".} =
  var json = jsonNull()
  assign(json.mget("identity"), toJson(uuid.asString()))
  assign(json.mget("displayName"), toJson(name))
  if extra != nil:
    for member, value in jsonMembers(extra[]):
      assign(json.mget(member), value)
  Certificate.createWrappedCertificate(key, notBefore, expiration, a5, false, addr json, nil)

proc getXuid(T: typedesc[ExtendedCertificate], cert: Certificate): string {.impl: "extendedcertificate_getXuid".} =
  cert.getExtraData("XUID", toJson("")).asString("")

proc getIdentityName(T: typedesc[ExtendedCertificate], cert: Certificate): string {.impl: "extendedcertificate_getIdentityName".} =
  cert.getExtraData("displayName", toJson("")).asString("")
