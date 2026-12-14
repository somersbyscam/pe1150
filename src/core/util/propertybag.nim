import api
import game/components/componentstypes
import core/util/jsontext

proc construct(self: var PropertyBag) {.impl: "propertybag_construct".} =
  self.json = jsonNull()
  self.changeVersion = 0

proc construct(self: var PropertyBag, json: JsonValue) {.impl: "propertybag_constructV2".} =
  self.json = json
  self.changeVersion = 0

proc construct(self: var PropertyBag, text: string) {.impl: "propertybag_constructV3".} =
  self.json = jsonNull()
  self.changeVersion = 0
  discard jsonParse(text, self.json, true)

proc clone(self: PropertyBag): ref PropertyBag {.impl: "propertybag_clone".} =
  new(result)
  result.json = self.json
  result.changeVersion = 0

proc set(self: var PropertyBag, key: string, values: seq[bool]) {.impl: "propertybag_set".} =
  inc self.changeVersion
  let list = addr mget(self.json, key)
  list[].clear()
  for i, v in values:

    assign(mget(list[], i), toJson(int32(v)))

proc set(self: var PropertyBag, key: string, values: seq[int32]) {.impl: "propertybag_setV2".} =
  inc self.changeVersion
  let list = addr mget(self.json, key)
  list[].clear()
  for i, v in values:
    assign(mget(list[], i), toJson(v))

proc set(self: var PropertyBag, key: string, values: seq[string]) {.impl: "propertybag_setV3".} =
  inc self.changeVersion
  let list = addr mget(self.json, key)
  list[].clear()
  for i, v in values:
    assign(mget(list[], i), toJson(v))

proc has(self: PropertyBag, key: string): bool {.impl: "propertybag_has".} =
  if self.json.isNull or not self.json.isObject:
    return false
  not self.json[key].isNull

proc memberCount(self: PropertyBag): int32 {.impl: "propertybag_memberCount".} =
  if self.json.isNull:
    return 0
  if self.json.isObject: self.json.size else: 1

proc toString(self: PropertyBag): string {.impl: "propertybag_toString".} =
  self.json.toStyledString()

proc toJsonValue(self: PropertyBag): JsonValue {.impl: "propertybag_toJsonValue".} =
  self.json

proc getChangeVersion(self: PropertyBag): int32 {.impl: "propertybag_getChangeVersion".} =
  self.changeVersion

proc setChangeVersion(self: var PropertyBag, version: int32) {.impl: "propertybag_setChangeVersion".} =
  self.changeVersion = version
