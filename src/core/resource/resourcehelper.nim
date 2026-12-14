import api
import game/components/componentstypes

proc deserializePackStackEntry(T: typedesc[ResourceHelper], json: JsonValue, identity: var PackIdVersion, a2: string): bool {.impl: "resourcehelper_deserializePackStackEntry".} =
  if not json.isObject:
    return false
  let idText = json["pack_id"].asString("")
  var id = MceUUID.fromString(idText)
  if id.hi == 0 and id.lo == 0:
    let hash = newCryptoHashHash(CryptoHashHashType(0))
    let data = a2 & idText
    CryptoHashHash_update(hash, cast[pointer](data.cstring), uint32(data.len))
    id = hash.getUUID()
  var version: SemVersion
  construct(version)
  let value = json["version"]
  if value.isString:
    discard SemVersion.fromString(value.asString(""), version)

    if not version.validVersion and not version.unk16:
      construct(version, 1'u16, 0'u16, 0'u16, "", "", false)
  elif value.isArray and value.size == 3 and value[0].isConvertibleTo(jvUInt) and
      value[1].isConvertibleTo(jvUInt) and value[2].isConvertibleTo(jvUInt):
    construct(version, uint16(value[0].asUInt(0) and 0xffff'u32), uint16(value[1].asUInt(0) and 0xffff'u32),
              uint16(value[2].asUInt(0) and 0xffff'u32), "", "", false)
  identity = initPackIdVersion(id, version)
  true

proc serializePackStackEntry(T: typedesc[ResourceHelper], identity: PackIdVersion, json: var JsonValue) {.impl: "resourcehelper_serializePackStackEntry".} =
  json["pack_id"] = toJson(identity.id.asString())
  var version = jsonNull()
  version.append(toJson(int32(identity.version.getMajor())))
  version.append(toJson(int32(identity.version.getMinor())))
  version.append(toJson(int32(identity.version.getPatch())))
  json["version"] = version
