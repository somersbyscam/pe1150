import api

proc setLoaded(self: var SoundItem, loaded: bool) {.impl: "sounditem_setLoaded".} =
  self.loaded = loaded

proc getLoaded(self: SoundItem): bool {.impl: "sounditem_getLoaded".} =
  self.loaded

proc getSoundName(self: SoundItem): string {.impl: "sounditem_getSoundName".} =
  self.soundName

proc getVolume(self: SoundItem): float32 {.impl: "sounditem_getVolume".} =
  self.volume

proc getMinDistance(self: SoundItem): float32 {.impl: "sounditem_getMinDistance".} =
  self.minDistance

proc isStream(self: SoundItem): bool {.impl: "sounditem_isStream".} =
  self.stream

proc is3D(self: SoundItem): bool {.impl: "sounditem_is3D".} =
  self.positional
