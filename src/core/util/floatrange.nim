import api
import game/components/componentstypes

proc getValue(self: FloatRange, random: var Random): float32 {.impl: "floatrange_getValue".} =
  let r = random.genrand_int32()
  (self.max - self.min) * float32(float64(r) * 2.3283064365386963e-10) + self.min

proc parseJson(self: var FloatRange, json: JsonValue): bool {.impl: "floatrange_parseJson".} =
  if json.isNull():
    return false
  if json.isNumeric():
    let v = json.asFloat(0'f32)
    self.min = v
    self.max = v
    return true
  if json.isObject():
    self.min = json["range_min"].asFloat(0'f32)
    self.max = json["range_max"].asFloat(0'f32)
    return true
  if json.isArray() and json.size() > 1:
    self.min = json[0].asFloat(0'f32)
    self.max = json[1].asFloat(0'f32)
    if not (self.max >= self.min):
      swap(self.min, self.max)
  false
