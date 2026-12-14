import api
import game/components/componentstypes
import core/util/jsontext

proc base64UrlDecode(data: string): string =
  var text = data
  for c in text.mitems:
    if c == '-':
      c = '+'
  for c in text.mitems:
    if c == '_':
      c = '/'
  for c in text.mitems:
    if c == ',':
      c = '='
  Util.base64_decode(text)

proc base64UrlEncode(data: string): string =
  result = Util.base64_encode(data, false)
  for c in result.mitems:
    if c == '+':
      c = '-'
  for c in result.mitems:
    if c == '/':
      c = '_'
  for c in result.mitems:
    if c == '=':
      c = ','

proc findAlgorithmByName(name: string): int =
  for i in 0 ..< WebToken.algorithms.len:
    if WebToken.algorithms[i].name == name:
      return i
  -1

proc findAlgorithmBySystem(system: CryptoAsymmetricSystem): int =
  for i in 0 ..< WebToken.algorithms.len:
    if int32(WebToken.algorithms[i].system) == int32(system):
      return i
  -1

func byteAt(s: string, i: int): uint8 =
  if i >= 0 and i < s.len: uint8(s[i]) else: 0'u8

proc destruct(self: WebToken) {.impl: "webtoken_destruct".} =
  discard

proc construct(self: WebToken, other: WebToken) {.impl: "webtoken_construct".} =
  self.headerRaw = other.headerRaw
  self.headerInfo = other.headerInfo
  self.dataRaw = other.dataRaw
  self.dataInfo = other.dataInfo
  self.signature = other.signature

proc construct(self: WebToken, token: string) {.impl: "webtoken_constructV2".} =
  self.headerRaw = ""
  self.headerInfo = jsonNull()
  self.dataRaw = ""
  self.dataInfo = jsonNull()
  self.signature = ""
  var rest = token
  var parts: seq[string]
  while true:
    let pos = rest.find('.')
    if pos < 0:
      break
    parts.add(rest[0 ..< pos])
    rest = rest[min(pos + 1, rest.len) .. ^1]
  parts.add(rest)
  if parts.len == 3:
    self.headerRaw = parts[0]
    self.dataRaw = parts[1]
    self.signature = parts[2]
  self.parse(self.headerInfo, self.headerRaw)
  self.parse(self.dataInfo, self.dataRaw)

proc parse(self: WebToken, value: var JsonValue, data: string) {.impl: "webtoken_parse".} =
  var reader = initJsonReader()
  if data != "":
    discard reader.parse(base64UrlDecode(data), value, false)

proc signatureToDER(self: WebToken): string {.impl: "webtoken_signatureToDER".} =
  let raw = base64UrlDecode(self.signature)
  let half = raw.len shr 1
  var rLen = 0
  if half != 0:
    var left = half
    var i = 0
    while true:
      rLen = left
      if raw[i] != '\0':
        break
      inc i
      rLen = left - 1
      if left <= 1:
        break
      left = rLen
  let rPad = int(byteAt(raw, half - rLen) shr 7)
  let rTotal = rPad + rLen
  var sLen = 0
  if half != 0:
    var left = half
    var i = half
    while true:
      sLen = left
      if raw[i] != '\0':
        break
      inc i
      sLen = left - 1
      if left <= 1:
        break
      left = sLen
  let sPad = int(byteAt(raw, half * 2 - sLen) shr 7)
  let sTotal = sPad + sLen
  let total = rTotal + 4 + sTotal
  if total >= 0x100:
    return ""
  var lenBytes = 1
  if total < 0x80:
    result = newString(rTotal + 6 + sTotal)
  else:
    result = newString(rTotal + 7 + sTotal)
    result[1] = char(0x81)
    lenBytes = 2
  result[0] = char(0x30)
  result[lenBytes] = char(total and 0xff)
  result[lenBytes + 1] = char(2)
  result[lenBytes + 2] = char(rTotal and 0xff)
  for i in 0 ..< rLen:
    result[lenBytes + rPad + 3 + i] = raw[i + (half - rLen)]
  let sPos = rTotal + 3 + lenBytes
  result[sPos] = char(2)
  result[sPos + 1] = char(sTotal and 0xff)
  for i in 0 ..< sLen:
    result[i + rPad + sPad + 5 + lenBytes + rLen] = raw[i + ((raw.len and not 1) - sLen)]

proc DERToSignature(self: WebToken, der: string, a1: int32) {.impl: "webtoken_DERToSignature".} =
  self.signature = base64UrlEncode(WebToken.DERToBinary(der, a1))

proc DERToBinary(T: typedesc[WebToken], der: string, a1: int32): string {.impl: "webtoken_DERToBinary".} =
  if der.len < 8 or der[0] != '0':
    return ""
  var start = 2
  if cast[int8](der[1]) < 1:
    start = 3
    if uint8(der[1]) != 0x81'u8:
      return ""
  let rSize = int(cast[int8](byteAt(der, start + 1)))
  let sTag = start + 2 + rSize
  var rLen = rSize
  if rSize >= 1:
    var left = rSize
    var i = start + 2
    while true:
      rLen = left
      if byteAt(der, i) != 0:
        break
      inc i
      rLen = left - 1
      if left <= 1:
        break
      left = rLen
  let sSize = int(cast[int8](byteAt(der, sTag + 1)))
  var sLen = sSize
  if sSize >= 1:
    var left = sSize
    var i = start + rSize + 4
    while true:
      sLen = left
      if byteAt(der, i) != 0:
        break
      inc i
      sLen = left - 1
      if left <= 1:
        break
      left = sLen
  var half = rLen
  if rLen < sLen:
    half = sLen
  let wanted = int(a1 div 2)
  if half < wanted:
    half = wanted
  let declared = int(byteAt(der, start - 1))
  if not (declared == der.len - start and declared == rSize + 4 + sSize and byteAt(der, start) == 2 and
      byteAt(der, sTag) == 2):
    return ""
  result = newString(half * 2)
  for i in 0 ..< rLen:
    result[half - rLen + i] = char(byteAt(der, start + 2 + rSize - rLen + i))
  for i in 0 ..< sLen:
    result[half * 2 - sLen + i] = char(byteAt(der, start + 4 + rSize + sSize - sLen + i))

proc verify(self: WebToken, trustedKeys: seq[string]): bool {.impl: "webtoken_verify".} =
  let x5u = self.headerInfo.get("x5u", toJson("")).asString("")
  let alg = self.headerInfo.get("alg", toJson("")).asString("")
  let index = findAlgorithmByName(alg)
  if index < 0 or x5u == "":
    return false
  if x5u notin trustedKeys:
    return false
  let algorithm = WebToken.algorithms[index]
  let data = self.headerRaw & "." & self.dataRaw
  let signature = if algorithm.signatureSize == 0: self.signature else: self.signatureToDER()
  let key = newKeyManager(x5u, algorithm.system)
  key.verify(data, signature, algorithm.hashType)

proc createFromData(T: typedesc[WebToken], data: JsonValue, key: PrivateKeyManager): WebToken {.impl: "webtoken_createFromData".} =
  var header = jsonNull()
  let index = findAlgorithmBySystem(key.asymmetric.system)
  if index < 0:
    return nil
  let algorithm = WebToken.algorithms[index]
  header["alg"] = toJson(algorithm.name)
  header["x5u"] = toJson(key.getPublicKey())
  let headerRaw = base64UrlEncode(jsonWriteFast(header))
  let dataRaw = base64UrlEncode(jsonWriteFast(data))
  let signed = key.sign(headerRaw & "." & dataRaw, algorithm.hashType)
  if signed == "":
    return nil
  result = newWebToken()
  result.headerRaw = headerRaw
  assign(result.headerInfo, header)
  result.dataRaw = dataRaw
  assign(result.dataInfo, data)
  let binary = if algorithm.signatureSize == 0: signed else: WebToken.DERToBinary(signed, algorithm.signatureSize)
  result.signature = base64UrlEncode(binary)

proc getSignerPublicKey(self: WebToken): string {.impl: "webtoken_getSignerPublicKey".} =
  self.headerInfo.get("x5u", toJson("")).asString("")

proc toString(self: WebToken): string {.impl: "webtoken_toString".} =
  self.headerRaw & "." & self.dataRaw & "." & self.signature

proc construct(self: WebToken) {.impl: "webtoken_constructV3".} =
  self.headerRaw = ""
  self.headerInfo = jsonNull()
  self.dataRaw = ""
  self.dataInfo = jsonNull()
  self.signature = ""
