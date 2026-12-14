import api
import game/components/componentstypes
import audio/audioutil

proc getVolume(self: Sound, random: var Random): float32 {.impl: "sound_getVolume".} =
  if self.maxVolume > self.minVolume:
    randomSpread(random, self.minVolume, self.maxVolume)
  else:
    self.maxVolume

proc getPitch(self: Sound, random: var Random): float32 {.impl: "sound_getPitch".} =
  if self.maxPitch > self.minPitch:
    randomSpread(random, self.minPitch, self.maxPitch)
  else:
    self.maxPitch

proc construct(self: var Sound, name: string, volume: float32, pitch: float32) {.impl: "sound_construct".} =
  self.name = name
  self.minVolume = volume
  self.minPitch = pitch
  self.maxVolume = volume
  self.maxPitch = pitch

proc construct(self: var Sound, name: string, minVolume: float32, maxVolume: float32, minPitch: float32, maxPitch: float32) {.impl: "sound_constructV2".} =
  self.name = name
  self.minVolume = minVolume
  self.minPitch = minPitch
  self.maxVolume = maxVolume
  self.maxPitch = maxPitch

proc construct(self: var Sound, json: JsonValue, name: string, minVolume: float32, maxVolume: float32, minPitch: float32, maxPitch: float32) {.impl: "sound_constructV3".} =
  self.name = name
  self.minVolume = minVolume
  self.minPitch = minPitch
  self.maxVolume = maxVolume
  self.maxPitch = maxPitch
  self.parse(json)

proc parse(self: var Sound, json: JsonValue) {.impl: "sound_parse".} =
  if not json.isObject:
    self.name = json.asString(self.name)
  else:
    self.name = json["sound"].asString(self.name)
    if not json["pitch"].isNull:
      discard JsonUtil.parseRange(json["pitch"], self.minPitch, self.maxPitch)
    if not json["volume"].isNull:
      discard JsonUtil.parseRange(json["volume"], self.minVolume, self.maxVolume)
