import ../sound/[fmodsound, sounddevice]

proc installAudioHooks*() =
  installFmodHooks(SoundSetup(silent: false))

proc pauseAudio*(paused: bool) =
  soundDevicePause(paused)

proc closeAudio*() =
  soundDeviceClose()
