import api
import game/components/componentstypes

proc destruct(self: PackError) {.impl: "packerror_destruct".} =
  discard

proc getLocErrorMessage(self: PackError): string {.impl: "packerror_getLocErrorMessage".} =
  let map = self.getLocErrorMessageMap()
  if self.errorValue notin map:
    return ""
  I18n.get(map.getOrDefault(self.errorValue), self.errorParameters)

proc getErrorValue(self: PackError): int32 {.impl: "packerror_getErrorValue".} =
  self.errorValue

proc getErrorParameters(self: PackError): seq[string] {.impl: "packerror_getErrorParameters".} =
  self.errorParameters

proc getEventErrorMessage(self: PackError): string {.impl: "packerror_getEventErrorMessage".} =
  let map = self.getEventErrorMessageMap()
  let fmt = map.getOrDefault(self.errorValue)
  if fmt.len == 0:
    return ""
  if self.errorParameters.len != 0:
    return Util.format(fmt, [fmtArg(self.errorParameters[0])])
  fmt

proc serialize(self: PackError, json: var JsonValue) {.impl: "packerror_serialize".} =
  json["type"] = toJson(int32(self.packErrorType))
  json["key"] = toJson(self.errorValue)
  var params = jsonNull()
  for p in self.errorParameters:
    params.append(toJson(p))
  json["parameters"] = params

proc deserialize(self: PackError, json: JsonValue) {.impl: "packerror_deserialize".} =
  self.errorValue = json["key"].asInt(0)
  for p in json["parameters"]:
    self.errorParameters.add p.asString("")

proc getPackErrorType(self: PackError): PackErrorType {.impl: "packerror_getPackErrorType".} =
  self.packErrorType
