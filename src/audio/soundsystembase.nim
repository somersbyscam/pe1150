import api

proc play(self: SoundSystemBase, name: string) {.impl: "soundsystembase_play".} =
  discard

proc pause(self: SoundSystemBase, name: string) {.impl: "soundsystembase_pause".} =
  discard
