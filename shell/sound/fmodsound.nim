import std/[strutils, tables]
import system/ansi_c
import api
import mixer, streams, sounddevice

export mixer, sounddevice

type
  FmodCallStat* = object
    name*: string
    count*: int
    first*: int

  SoundSetup* = object
    silent*: bool
    captureSeconds*: int

const
  soundRate* = 48000
  typeFsb = 5'i32
  typeOgg = 10'i32
  typeWav = 15'i32
  modeOpenMemory = 0x800'u32
  modeCreateStream = 0x80'u32
  assetUrl = "file:///android_asset/"

var
  fmodCalls: OrderedTable[string, FmodCallStat]
  fmodTrace: seq[string]
  fmodTotal: int
  lock: int32
  setup: SoundSetup
  systemToken: int32
  theMixer: ptr Mixer

const traceLimit = 600

proc hx(p: pointer): string = "0x" & toHex(cast[uint](p) and 0xffffffff'u, 8)

proc counted(name: string): int {.raises: [].} =
  threadSpinLock(addr lock)
  inc fmodTotal
  if name notin fmodCalls:
    fmodCalls[name] = FmodCallStat(name: name, count: 0, first: fmodTotal)
  try:
    inc fmodCalls[name].count
    if fmodCalls[name].count <= 6 and fmodTrace.len < traceLimit:
      result = fmodTotal
  except KeyError:
    discard
  threadSpinUnlock(addr lock)

proc keep(at: int, name: string, detail: string) {.raises: [].} =
  threadSpinLock(addr lock)
  fmodTrace.add align($at, 6) & " " & name & "(" & detail & ")"
  threadSpinUnlock(addr lock)

template call(name: string, detail: untyped) =
  block:
    let at = counted(name)
    if at != 0:
      keep(at, name, detail)

proc fmodCallStats*(): seq[FmodCallStat] =
  for stat in fmodCalls.values:
    result.add stat

proc fmodCallTrace*(): seq[string] =
  fmodTrace

proc fmodCallTotal*(): int = fmodTotal

proc soundMixer*(): ptr Mixer =
  theMixer

func v(p: Vec3): Vec3f = Vec3f(x: p.x, y: p.y, z: p.z)

proc yieldNow() {.nimcall, gcsafe, raises: [].} =
  {.cast(gcsafe).}:
    threadYield()

proc loadFile(path: cstring, limit: int, size: var int): pointer {.nimcall, gcsafe, raises: [].} =
  {.cast(gcsafe).}:
    let name = $path
    if name.len == 0:
      return nil
    if name.startsWith(assetUrl):
      let manager = AppPlatform_android23.getAssetManager()
      if manager == nil or name.len == assetUrl.len:
        return nil
      let asset = assetOpen(manager, name.substr(assetUrl.len), 3)
      if asset == nil:
        return nil
      let length = int(assetGetLength(asset))
      let want = if limit >= 0: min(limit, length) else: length
      result = c_malloc(csize_t(max(want, 1)))
      if result != nil and want > 0 and int(assetRead(asset, result, uint32(want))) != want:
        c_free(result)
        result = nil
      assetClose(asset)
      size = want
      return
    let file = stdioFopen(name, "rb")
    if file == nil:
      return nil
    discard stdioFseek(file, 0, 2)
    let length = int(stdioFtell(file))
    discard stdioFseek(file, 0, 0)
    let want = if limit >= 0: min(limit, length) else: length
    if want > 0:
      result = c_malloc(csize_t(want))
      if result != nil and int(stdioFread(result, 1, uint32(want), file)) != want:
        c_free(result)
        result = nil
    discard stdioFclose(file)
    size = want

proc installFmodHooks*(config = SoundSetup(silent: true)) =
  setup = config
  nbFmodSystemCreateHook = proc (system: var pointer): int32 {.nimcall, raises: [].} =
    system = addr systemToken
    call("FMOD_System_Create", "-> " & hx(system))
    0
  nbFmodSystemGetVersionHook = proc (system: pointer, version: var uint32): int32 {.nimcall, raises: [].} =

    version = 0x00010607'u32
    call("System::getVersion", "-> 0x00010607")
    0
  nbFmodSystemSetOutputHook = proc (system: pointer, output: int32): int32 {.nimcall, raises: [].} =
    call("System::setOutput", "output " & $output)
    0
  nbFmodSystemInitHook = proc (system: pointer, maxChannels: int32, flags: uint32, extraDriverData: pointer): int32 {.nimcall, raises: [].} =
    if theMixer == nil:
      theMixer = mixerCreate(maxChannels, soundRate)
      if theMixer != nil:
        theMixer.yieldProc = yieldNow
        soundCaptureStart(setup.captureSeconds, soundRate)
        if not soundDeviceOpen(theMixer, setup.silent):
          mixerDestroy(theMixer)
          theMixer = nil
    call("System::init", "maxChannels " & $maxChannels & ", flags 0x" & toHex(flags, 8) & " -> " &
      (if theMixer != nil: "output " & soundDeviceBackend() & ", " & $soundRate & " Hz" else: "no output"))
    if theMixer != nil: 0 else: nbFmodFailed
  nbFmodSystemSet3DSettingsHook = proc (system: pointer, dopplerScale: float32, distanceFactor: float32, rolloffScale: float32): int32 {.nimcall, raises: [].} =
    call("System::set3DSettings", "doppler " & $dopplerScale & ", distance " & $distanceFactor & ", rolloff " & $rolloffScale)
    if theMixer == nil: return nbFmodFailed
    mixerSet3DSettings(theMixer, dopplerScale, distanceFactor, rolloffScale)
    0
  nbFmodSystemCreateChannelGroupHook = proc (system: pointer, name: string, group: var pointer): int32 {.nimcall, raises: [].} =
    group = if theMixer != nil: mixerCreateGroup(theMixer) else: nil
    call("System::createChannelGroup", "\"" & name & "\" -> " & hx(group))
    if group != nil: 0 else: nbFmodFailed
  nbFmodSystemGetMasterChannelGroupHook = proc (system: pointer, group: var pointer): int32 {.nimcall, raises: [].} =
    group = if theMixer != nil: mixerMasterGroup(theMixer) else: nil
    call("System::getMasterChannelGroup", "-> " & hx(group))
    if group != nil: 0 else: nbFmodFailed
  nbFmodChannelGroupAddGroupHook = proc (parent: pointer, child: pointer, propagateDspClock: bool): int32 {.nimcall, raises: [].} =
    call("ChannelGroup::addGroup", hx(parent) & " <- " & hx(child) & ", propagate " & $propagateDspClock)
    if theMixer == nil: return nbFmodFailed
    mixerAddGroup(theMixer, parent, child)
  nbFmodSystemGetNumDriversHook = proc (system: pointer, count: var int32): int32 {.nimcall, raises: [].} =
    count = 1
    call("System::getNumDrivers", "-> 1")
    0
  nbFmodSystemGetDriverInfoHook = proc (system: pointer, id: int32, nameLength: int32, guid: var SoundSystemGUID): int32 {.nimcall, raises: [].} =
    guid = SoundSystemGUID()
    call("System::getDriverInfo", "id " & $id)
    0
  nbFmodSystemSetDriverHook = proc (system: pointer, id: int32): int32 {.nimcall, raises: [].} =
    call("System::setDriver", "id " & $id)
    0
  nbFmodSystemCloseHook = proc (system: pointer): int32 {.nimcall, raises: [].} =
    call("System::close", "")
    if theMixer != nil:

      soundDeviceClose()
      mixerDestroy(theMixer)
      theMixer = nil
    0
  nbFmodSystemReleaseHook = proc (system: pointer): int32 {.nimcall, raises: [].} =
    call("System::release", "")
    0
  nbFmodSystemMixerSuspendHook = proc (system: pointer): int32 {.nimcall, raises: [].} =
    call("System::mixerSuspend", "")
    if theMixer == nil: return nbFmodFailed
    mixerSuspend(theMixer, true)
    soundDevicePause(true)
    0
  nbFmodSystemMixerResumeHook = proc (system: pointer): int32 {.nimcall, raises: [].} =
    call("System::mixerResume", "")
    if theMixer == nil: return nbFmodFailed
    soundDevicePause(false)
    mixerSuspend(theMixer, false)
    0
  nbFmodSystemUpdateHook = proc (system: pointer): int32 {.nimcall, raises: [].} =
    call("System::update", "")
    if theMixer == nil: return nbFmodFailed
    mixerUpdate(theMixer)
    0
  nbFmodSystemCreateSoundHook = proc (system: pointer, data: string, mode: uint32, length: uint32, sound: var pointer): int32 {.nimcall, raises: [].} =
    var made: ptr mixer.Sound
    var kind = "?"
    result = nbFmodFailed
    let size = min(int(length), data.len)
    if theMixer != nil and (mode and modeOpenMemory) != 0 and size > 0:
      let bytes = cast[Bytes](unsafeAddr data[0])
      if isOgg(bytes, size):
        kind = "ogg"
        var channels, rate: int32
        var frames: int
        let samples = vorbisDecode(bytes, size, channels, rate, frames)
        if samples != nil:
          result = mixerCreatePcm(theMixer, samples, frames, channels, rate, mode, made)
          c_free(samples)
        else:
          result = resFormat
        soundSetTag(made, typeOgg)
      else:
        kind = if isFsb5(bytes, size): "fsb5" elif isWave(bytes, size): "wav" else: "?"
        result = mixerCreateSound(theMixer, bytes, size, mode, made)
        soundSetTag(made, if kind == "wav": typeWav else: typeFsb)
    sound = made
    call("System::createSound", kind & " of " & $length & " bytes, mode 0x" & toHex(mode, 8) & " -> " & (if result == 0: hx(sound) else: "error " & $result))
  nbFmodSystemCreateStreamHook = proc (system: pointer, path: string, mode: uint32, sound: var pointer): int32 {.nimcall, raises: [].} =
    var made: ptr mixer.Sound
    var kind: cstring = "?"
    result = nbFmodFailed
    if theMixer != nil:
      result = streamCreate(theMixer, loadFile, cstring(path), mode or modeCreateStream, made, kind)
      soundSetTag(made, if kind == "ogg": typeOgg elif kind == "wav": typeWav else: typeFsb)
    sound = made
    call("System::createStream", "\"" & path & "\", mode 0x" & toHex(mode, 8) & " -> " & (if result == 0: $kind & " " & hx(sound) else: "error " & $result))
  nbFmodSystemPlaySoundHook = proc (system: pointer, sound: pointer, group: pointer, paused: bool, channel: var pointer): int32 {.nimcall, raises: [].} =
    result = if theMixer != nil: mixerPlay(theMixer, cast[ptr mixer.Sound](sound), group, paused, channel) else: nbFmodFailed
    call("System::playSound", "sound " & hx(sound) & ", group " & hx(group) & ", paused " & $paused & " -> " & (if result == 0: hx(channel) else: "error " & $result))
  nbFmodSystemGetSoftwareFormatHook = proc (system: pointer, sampleRate: var int32): int32 {.nimcall, raises: [].} =
    sampleRate = soundRate
    call("System::getSoftwareFormat", "-> " & $soundRate)
    0
  nbFmodSystemSet3DListenerAttributesHook = proc (system: pointer, listener: int32, pos: Vec3, vel: Vec3, forward: Vec3, up: Vec3): int32 {.nimcall, raises: [].} =
    call("System::set3DListenerAttributes", "listener " & $listener & ", pos " & $pos.x & " " & $pos.y & " " & $pos.z)
    if theMixer == nil: return nbFmodFailed
    mixerSetListener(theMixer, v(pos), v(vel), v(forward), v(up))
  nbFmodSoundReleaseHook = proc (sound: pointer): int32 {.nimcall, raises: [].} =
    call("Sound::release", hx(sound))
    if theMixer == nil: return nbFmodFailed
    soundRelease(cast[ptr mixer.Sound](sound))
  nbFmodSoundGetTypeHook = proc (sound: pointer, soundType: var int32): int32 {.nimcall, raises: [].} =
    soundType = if theMixer != nil: soundTag(cast[ptr mixer.Sound](sound)) else: 0
    call("Sound::getFormat", hx(sound) & " -> type " & $soundType)
    0
  nbFmodSoundSetModeHook = proc (sound: pointer, mode: uint32): int32 {.nimcall, raises: [].} =
    call("Sound::setMode", hx(sound) & ", mode 0x" & toHex(mode, 8))
    if theMixer == nil: return nbFmodFailed
    soundSetMode(cast[ptr mixer.Sound](sound), mode)
  nbFmodSoundSet3DMinMaxDistanceHook = proc (sound: pointer, minDistance: float32, maxDistance: float32): int32 {.nimcall, raises: [].} =
    call("Sound::set3DMinMaxDistance", hx(sound) & ", min " & $minDistance & ", max " & $maxDistance)
    if theMixer == nil: return nbFmodFailed
    soundSetMinMax(cast[ptr mixer.Sound](sound), minDistance, maxDistance)
  nbFmodSoundGetNumSubSoundsHook = proc (sound: pointer, count: var int32): int32 {.nimcall, raises: [].} =
    count = if theMixer != nil: soundSubCount(cast[ptr mixer.Sound](sound)) else: 0
    call("Sound::getNumSubSounds", hx(sound) & " -> " & $count)
    0
  nbFmodSoundGetSubSoundHook = proc (sound: pointer, index: int32, subSound: var pointer): int32 {.nimcall, raises: [].} =
    subSound = if theMixer != nil: soundSub(cast[ptr mixer.Sound](sound), index) else: nil
    call("Sound::getSubSound", hx(sound) & ", index " & $index & " -> " & hx(subSound))
    if subSound != nil: 0 else: resInvalidParam
  nbFmodChannelSetVolumeHook = proc (channel: pointer, volume: float32): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setVolume", hx(channel) & ", " & $volume)
    if theMixer == nil: return nbFmodFailed
    controlSetVolume(theMixer, channel, volume)
  nbFmodChannelSetPitchHook = proc (channel: pointer, pitch: float32): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setPitch", hx(channel) & ", " & $pitch)
    if theMixer == nil: return nbFmodFailed
    controlSetPitch(theMixer, channel, pitch)
  nbFmodChannelSetPausedHook = proc (channel: pointer, paused: bool): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setPaused", hx(channel) & ", " & $paused)
    if theMixer == nil: return nbFmodFailed
    controlSetPaused(theMixer, channel, paused)
  nbFmodChannelSetMuteHook = proc (channel: pointer, muted: bool): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setMute", hx(channel) & ", " & $muted)
    if theMixer == nil: return nbFmodFailed
    controlSetMute(theMixer, channel, muted)
  nbFmodChannelStopHook = proc (channel: pointer): int32 {.nimcall, raises: [].} =
    call("ChannelControl::stop", hx(channel))
    if theMixer == nil: return nbFmodFailed
    controlStop(theMixer, channel)
  nbFmodChannelSet3DAttributesHook = proc (channel: pointer, pos: Vec3, vel: Vec3): int32 {.nimcall, raises: [].} =
    call("ChannelControl::set3DAttributes", hx(channel) & ", pos " & $pos.x & " " & $pos.y & " " & $pos.z)
    if theMixer == nil: return nbFmodFailed
    controlSet3D(theMixer, channel, v(pos), v(vel))
  nbFmodChannelIsPlayingHook = proc (channel: pointer, playing: var bool): int32 {.nimcall, raises: [].} =
    playing = false
    result = if theMixer != nil: controlIsPlaying(theMixer, channel, playing) else: nbFmodFailed
    call("ChannelControl::isPlaying", hx(channel) & " -> " & $playing)
  nbFmodChannelGetDspClockHook = proc (channel: pointer, dspClock: ptr uint64, parentClock: ptr uint64): int32 {.nimcall, raises: [].} =
    if dspClock != nil:
      dspClock[] = 0
    if parentClock != nil:
      parentClock[] = 0
    result = if theMixer != nil: controlClock(theMixer, channel, dspClock, parentClock) else: nbFmodFailed
    call("ChannelControl::getDSPClock", hx(channel) & " -> " & (if parentClock != nil: $parentClock[] elif dspClock != nil: $dspClock[] else: ""))
  nbFmodChannelAddFadePointHook = proc (channel: pointer, dspClock: uint64, volume: float32): int32 {.nimcall, raises: [].} =
    call("ChannelControl::addFadePoint", hx(channel) & ", clock " & $dspClock & ", volume " & $volume)
    if theMixer == nil: return nbFmodFailed
    controlAddFade(theMixer, channel, dspClock, volume)
  nbFmodChannelSetDelayHook = proc (channel: pointer, startClock: uint64, endClock: uint64, stopChannels: bool): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setDelay", hx(channel) & ", start " & $startClock & ", end " & $endClock & ", stop " & $stopChannels)
    if theMixer == nil: return nbFmodFailed
    controlSetDelay(theMixer, channel, startClock, endClock, stopChannels)
