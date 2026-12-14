import api

proc construct(self: var MusicManager, soundPlayer: SoundPlayer) {.impl: "musicmanager_construct".} =
  self.nextMusicDelay = 100
  self.soundPlayer = soundPlayer
  self.currentMusic = nil
  self.currentCategory = MusicCategory(0)
  construct(self.random)

proc update(self: var MusicManager, music: var Music) {.impl: "musicmanager_update".} =
  if self.currentMusic == nil:
    var delay: int32
    if int32(self.currentCategory) == int32(music.category):
      delay = self.nextMusicDelay
    else:
      delay = Math.nextInt(self.random, 0, music.minDelay div 2)
      self.nextMusicDelay = delay
      self.currentCategory = music.category
    self.nextMusicDelay = delay - 1
    if delay < 1:
      self.currentMusic = addr music
      self.currentCategory = music.category
      self.soundPlayer.playMusic(music.name)
      self.nextMusicDelay = 0x7fffffff
  else:
    if int32(music.category) != int32(self.currentMusic[].category):
      if self.soundPlayer.isPlayingMusicEvent(self.currentMusic[].name):
        self.soundPlayer.fadeToStopMusic()
    if not self.soundPlayer.isPlayingMusicEvent(self.currentMusic[].name):
      self.currentCategory = self.currentMusic[].category
      self.currentMusic = nil
      self.nextMusicDelay = Math.nextInt(self.random, music.minDelay, music.maxDelay)

proc startPlaying(self: var MusicManager, music: var Music) {.impl: "musicmanager_startPlaying".} =
  self.currentMusic = addr music
  self.currentCategory = music.category
  self.soundPlayer.playMusic(music.name)
  self.nextMusicDelay = 0x7fffffff

proc stopPlaying(self: var MusicManager) {.impl: "musicmanager_stopPlaying".} =
  if self.currentMusic != nil:
    self.soundPlayer.stopMusic()
    self.currentMusic = nil
    self.nextMusicDelay = 0
