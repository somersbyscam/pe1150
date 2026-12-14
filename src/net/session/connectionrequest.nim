import api
import game/components/componentstypes

proc create(T: typedesc[ConnectionRequest], a0: PrivateKeyManager, a1: Certificate, a2: string, a3: uint64, a4: string, a5: seq[uint8], a6: InputMode, a7: int32, a8: int32, a9: string, a10: string, a11: ADRole): ConnectionRequest {.impl: "connectionrequest_create".} =
  let certificateData = a1.toString()
  var data = jsonNull()
  data["ServerAddress"] = toJson(a2)
  data["ClientRandomId"] = toJson(cast[int64](a3))
  data["SkinId"] = toJson(a4)
  var skin = newString(a5.len)
  for i in 0 ..< a5.len:
    skin[i] = char(a5[i])
  data["SkinData"] = toJson(Util.base64_encode(skin, true))
  data["TenantId"] = toJson(a10)
  data["ADRole"] = toJson(int32(cast[uint32](int32(a11)) and 0xff'u32))
  data["GameVersion"] = toJson(Common.getGameVersionStringNet())
  if AppPlatform.isInitialized():
    data["DeviceModel"] = toJson(AppPlatform.singleton().getHardwareInformation().unk0)
  else:
    data["DeviceModel"] = toJson("")
  var deviceOS: int32 = -1
  if AppPlatform.isInitialized():
    deviceOS = AppPlatform.singleton().getBuildPlatform()
  data["DeviceOS"] = toJson(deviceOS)
  var defaultInputMode: int32 = 0
  if AppPlatform.isInitialized():
    defaultInputMode = int32(ord(AppPlatform.singleton().getDefaultInputMode()))
  data["DefaultInputMode"] = toJson(defaultInputMode)
  data["CurrentInputMode"] = toJson(int32(ord(a6)))
  data["UIProfile"] = toJson(a7)
  data["GuiScale"] = toJson(a8)
  data["LanguageCode"] = toJson(a9)
  newConnectionRequest(WebToken.createFromData(data, a0), certificateData)

proc construct(self: ConnectionRequest, rawToken: WebToken, certificateData: string) {.impl: "connectionrequest_construct".} =
  self.certificate = nil
  self.rawToken = rawToken
  self.certificateData = UnverifiedCertificate.fromString(certificateData)

proc construct(self: ConnectionRequest, other: ConnectionRequest) {.impl: "connectionrequest_constructV2".} =
  if other.certificateData == nil:
    self.certificateData = nil
  else:
    let unverified = UnverifiedCertificate()
    unverified.construct2(other.certificateData)
    self.certificateData = unverified
  if other.certificate == nil:
    self.certificate = nil
  else:
    let certificate = Certificate()
    certificate.construct2(other.certificate)
    self.certificate = certificate
  if other.rawToken == nil:
    self.rawToken = nil
  else:
    self.rawToken = newWebToken(other.rawToken)

proc destruct(self: ConnectionRequest) {.impl: "connectionrequest_destruct".} =
  discard

proc fromString(T: typedesc[ConnectionRequest], data: string): ConnectionRequest {.impl: "connectionrequest_fromString".} =
  let input = StringByteInput(idx: 0, size: int32(data.len), buffer: unsafeAddr data)
  let certificateData = BytesDataInput_readLongString(input)
  let token = input.readLongString()
  newConnectionRequest(newWebToken(token), certificateData)

proc toString(self: ConnectionRequest): string {.impl: "connectionrequest_toString".} =
  let output = StringByteOutput(buffer: addr result)
  if self.certificateData == nil:
    BytesDataOutput_writeLongString(output, self.certificate.toString())
  else:
    BytesDataOutput_writeLongString(output, self.certificateData.toString())
  if self.rawToken == nil:
    output.writeLongString("")
  else:
    output.writeLongString(self.rawToken.toString())

proc getCertificate(self: ConnectionRequest): Certificate {.impl: "connectionrequest_getCertificate".} =
  self.certificate

proc getServerAddress(self: ConnectionRequest): string {.impl: "connectionrequest_getServerAddress".} =
  self.getData("ServerAddress").asString("")

proc getData(self: ConnectionRequest, key: string): JsonValue {.impl: "connectionrequest_getData".} =
  if self.certificate == nil or self.rawToken == nil:
    return jsonNull()
  self.rawToken.dataInfo.get(key, toJson(""))

proc getClientRandomId(self: ConnectionRequest): int64 {.impl: "connectionrequest_getClientRandomId".} =
  cast[int64](self.getData("ClientRandomId").asUInt64(0))

proc getSkinId(self: ConnectionRequest): string {.impl: "connectionrequest_getSkinId".} =
  self.getData("SkinId").asString("")

proc getSkinData(self: ConnectionRequest): seq[uint8] {.impl: "connectionrequest_getSkinData".} =
  let decoded = Util.base64_decode(self.getData("SkinData").asString(""))
  result = newSeq[uint8](decoded.len)
  for i in 0 ..< decoded.len:
    result[i] = uint8(decoded[i])

proc getTenantId(self: ConnectionRequest): string {.impl: "connectionrequest_getTenantId".} =
  self.getData("TenantId").asString("")

proc getADRole(self: ConnectionRequest): ADRole {.impl: "connectionrequest_getADRole".} =
  ADRole(self.getData("ADRole").asInt(0) and 0xff)

proc getGameVersionString(self: ConnectionRequest): string {.impl: "connectionrequest_getGameVersionString".} =
  self.getData("GameVersion").asString("")

proc getDeviceModel(self: ConnectionRequest): string {.impl: "connectionrequest_getDeviceModel".} =
  self.getData("DeviceModel").asString("")

proc getDeviceOS(self: ConnectionRequest): int32 {.impl: "connectionrequest_getDeviceOS".} =
  self.getData("DeviceOS").asInt(0)

proc getDefaultInputMode(self: ConnectionRequest): int32 {.impl: "connectionrequest_getDefaultInputMode".} =
  self.getData("DefaultInputMode").asInt(0)

proc getCurrentInputMode(self: ConnectionRequest): int32 {.impl: "connectionrequest_getCurrentInputMode".} =
  self.getData("CurrentInputMode").asInt(0)

proc getUIProfile(self: ConnectionRequest): int32 {.impl: "connectionrequest_getUIProfile".} =
  self.getData("UIProfile").asInt(0)

proc getGuiScale(self: ConnectionRequest): int32 {.impl: "connectionrequest_getGuiScale".} =
  self.getData("GuiScale").asInt(0)

proc verify(self: ConnectionRequest, trustedKeys: seq[string], time: int64): bool {.impl: "connectionrequest_verify".} =
  self.certificate = nil
  let certificate = self.certificateData.verify(trustedKeys)
  if certificate != nil:
    if self.rawToken.verify(@[certificate.getIdentityPublicKey()]):
      self.certificate = self.validate(certificate, time)
  self.certificate != nil and self.rawToken != nil

proc validate(self: ConnectionRequest, certificate: Certificate, time: int64): Certificate {.impl: "connectionrequest_validate".} =
  if not certificate.validate(time):
    return nil
  certificate

proc verifySelfSigned(self: ConnectionRequest): bool {.impl: "connectionrequest_verifySelfSigned".} =
  self.certificate = nil
  let certificate = self.certificateData.verify(@[self.certificateData.getIdentityPublicKey()])
  if certificate != nil:
    self.certificate = self.validate(certificate, certificate.getNotBeforeDate())
  self.certificate != nil and self.rawToken != nil

proc getBinaryData(self: ConnectionRequest, key: string): string {.impl: "connectionrequest_getBinaryData".} =
  Util.base64_decode(self.getData(key).asString(""))
