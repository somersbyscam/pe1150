import api

proc destruct(self: NullSoundPlayer) {.impl: "nullsoundplayer_destruct".} =
  discard

proc play(self: NullSoundPlayer, name: string, pos: Vec3, volume: float32, pitch: float32) {.impl: "nullsoundplayer_play".} =
  discard

proc playUI(self: NullSoundPlayer, name: string, volume: float32, pitch: float32) {.impl: "nullsoundplayer_playUI".} =
  discard

proc playMusic(self: NullSoundPlayer, name: string) {.impl: "nullsoundplayer_playMusic".} =
  discard

proc isPlayingMusicEvent(self: NullSoundPlayer, name: string): bool {.impl: "nullsoundplayer_isPlayingMusicEvent".} =
  false

proc isPlayingMusic(self: NullSoundPlayer, name: string): bool {.impl: "nullsoundplayer_isPlayingMusic".} =
  false

proc fadeToStopMusic(self: NullSoundPlayer) {.impl: "nullsoundplayer_fadeToStopMusic".} =
  discard

proc stopMusic(self: NullSoundPlayer) {.impl: "nullsoundplayer_stopMusic".} =
  discard

proc stop(self: NullSoundPlayer, name: string) {.impl: "nullsoundplayer_stop".} =
  discard

proc stopAllSounds(self: NullSoundPlayer) {.impl: "nullsoundplayer_stopAllSounds".} =
  discard

proc registerLoop(self: NullSoundPlayer, name: string, callback: proc (a0: var LoopingSoundState) {.closure, raises: [].}): uint64 {.impl: "nullsoundplayer_registerLoop".} =
  0xffffffffffffffff'u64

proc unregisterLoop(self: NullSoundPlayer, id: uint64) {.impl: "nullsoundplayer_unregisterLoop".} =
  discard
