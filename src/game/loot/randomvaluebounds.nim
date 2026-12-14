import api
import gamemath
import game/components/componentstypes

proc getMin(self: RandomValueBounds): float32 {.impl: "randomvaluebounds_getMin".} =
  self.min

proc getMax(self: RandomValueBounds): float32 {.impl: "randomvaluebounds_getMax".} =
  self.max

proc floorToInt(v: float32): int32 =
  let t = ftoi(v)
  t -% int32(v < float32(t))

proc getInt(self: RandomValueBounds, random: var Random): int32 {.impl: "randomvaluebounds_getInt".} =
  Math.nextInt(random, floorToInt(self.min), floorToInt(self.max))

proc getFloat(self: RandomValueBounds, random: var Random): float32 {.impl: "randomvaluebounds_getFloat".} =
  Math.nextFloat(random, self.min, self.max)

proc matchesValue(self: RandomValueBounds, value: int32): bool {.impl: "randomvaluebounds_matchesValue".} =
  let v = float32(value)
  not (v > self.max) and self.min <= v

proc deserialize(self: var RandomValueBounds, json: JsonValue) {.impl: "randomvaluebounds_deserialize".} =
  if not json.isNumeric():
    self.min = json["min"].asFloat(0.0'f32)
    self.max = json["max"].asFloat(0.0'f32)
  else:
    self.min = json.asFloat(0.0'f32)
    self.max = self.min
