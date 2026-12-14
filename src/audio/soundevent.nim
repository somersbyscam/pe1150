import api

proc refreshLoadedSoundLookup(self: SoundEvent) {.impl: "soundevent_refreshLoadedSoundLookup".} =
  self.loadedLookup.setLen(0)
  for i in 0 ..< self.sounds.len:
    if self.sounds[i].loaded:
      self.loadedLookup.add int32(i)
