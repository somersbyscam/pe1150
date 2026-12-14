import api

proc destruct(self: var Music) {.impl: "music_destruct".} =
  discard

proc construct(self: var Music, category: MusicCategory, name: string, minDelay: int32, maxDelay: int32) {.impl: "music_construct".} =
  self.category = category
  self.name = name
  self.minDelay = minDelay
  self.maxDelay = maxDelay
