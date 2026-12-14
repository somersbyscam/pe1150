import std/[strutils, tables]
import api

type
  FmodCallStat* = object
    name*: string
    count*: int
    first*: int

var
  fmodCalls: OrderedTable[string, FmodCallStat]
  fmodTrace: seq[string]
  fmodTotal: int
  nextHandle: uint = 0x1000
  lock: int32

const traceLimit = 600

proc handle(kind: string): pointer {.raises: [].} =
  threadSpinLock(addr lock)
  nextHandle += 0x10
  result = cast[pointer](nextHandle)
  threadSpinUnlock(addr lock)

proc hx(p: pointer): string = "0x" & toHex(cast[uint](p), 4)

proc call(name: string, detail: string) {.raises: [].} =
  threadSpinLock(addr lock)
  inc fmodTotal
  if name notin fmodCalls:
    fmodCalls[name] = FmodCallStat(name: name, count: 0, first: fmodTotal)
  try:
    inc fmodCalls[name].count
    if fmodCalls[name].count <= 6 and fmodTrace.len < traceLimit:
      fmodTrace.add align($fmodTotal, 6) & " " & name & "(" & detail & ")"
  except KeyError:
    discard
  threadSpinUnlock(addr lock)

proc fmodCallStats*(): seq[FmodCallStat] =
  for stat in fmodCalls.values:
    result.add stat

proc fmodCallTrace*(): seq[string] =
  fmodTrace

proc fmodCallTotal*(): int = fmodTotal

proc magic(data: string): string =
  if data.len >= 4:
    let head = data.substr(0, 3)
    if head == "FSB5": return "fsb5"
    if head == "OggS": return "ogg"
    if head == "RIFF": return "wav"
  "?"

proc installFmodHooks*() =
  nbFmodSystemCreateHook = proc (system: var pointer): int32 {.nimcall, raises: [].} =
    system = handle("system")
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
    call("System::init", "maxChannels " & $maxChannels & ", flags 0x" & toHex(flags, 8))
    0
  nbFmodSystemSet3DSettingsHook = proc (system: pointer, dopplerScale: float32, distanceFactor: float32, rolloffScale: float32): int32 {.nimcall, raises: [].} =
    call("System::set3DSettings", "doppler " & $dopplerScale & ", distance " & $distanceFactor & ", rolloff " & $rolloffScale)
    0
  nbFmodSystemCreateChannelGroupHook = proc (system: pointer, name: string, group: var pointer): int32 {.nimcall, raises: [].} =
    group = handle("group " & name)
    call("System::createChannelGroup", "\"" & name & "\" -> " & hx(group))
    0
  nbFmodSystemGetMasterChannelGroupHook = proc (system: pointer, group: var pointer): int32 {.nimcall, raises: [].} =
    group = handle("master group")
    call("System::getMasterChannelGroup", "-> " & hx(group))
    0
  nbFmodChannelGroupAddGroupHook = proc (parent: pointer, child: pointer, propagateDspClock: bool): int32 {.nimcall, raises: [].} =
    call("ChannelGroup::addGroup", hx(parent) & " <- " & hx(child) & ", propagate " & $propagateDspClock)
    0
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
    0
  nbFmodSystemReleaseHook = proc (system: pointer): int32 {.nimcall, raises: [].} =
    call("System::release", "")
    0
  nbFmodSystemMixerSuspendHook = proc (system: pointer): int32 {.nimcall, raises: [].} =
    call("System::mixerSuspend", "")
    0
  nbFmodSystemMixerResumeHook = proc (system: pointer): int32 {.nimcall, raises: [].} =
    call("System::mixerResume", "")
    0
  nbFmodSystemUpdateHook = proc (system: pointer): int32 {.nimcall, raises: [].} =
    call("System::update", "")
    0
  nbFmodSystemCreateSoundHook = proc (system: pointer, data: string, mode: uint32, length: uint32, sound: var pointer): int32 {.nimcall, raises: [].} =
    sound = handle("sound " & magic(data))
    call("System::createSound", magic(data) & " of " & $length & " bytes, mode 0x" & toHex(mode, 8) & " -> " & hx(sound))
    0
  nbFmodSystemCreateStreamHook = proc (system: pointer, path: string, mode: uint32, sound: var pointer): int32 {.nimcall, raises: [].} =
    sound = handle("stream")
    call("System::createStream", "\"" & path & "\", mode 0x" & toHex(mode, 8) & " -> " & hx(sound))
    0
  nbFmodSystemPlaySoundHook = proc (system: pointer, sound: pointer, group: pointer, paused: bool, channel: var pointer): int32 {.nimcall, raises: [].} =
    channel = handle("channel")
    call("System::playSound", "sound " & hx(sound) & ", group " & hx(group) & ", paused " & $paused & " -> " & hx(channel))
    0
  nbFmodSystemGetSoftwareFormatHook = proc (system: pointer, sampleRate: var int32): int32 {.nimcall, raises: [].} =
    sampleRate = 48000
    call("System::getSoftwareFormat", "-> 48000")
    0
  nbFmodSystemSet3DListenerAttributesHook = proc (system: pointer, listener: int32, pos: Vec3, vel: Vec3, forward: Vec3, up: Vec3): int32 {.nimcall, raises: [].} =
    call("System::set3DListenerAttributes", "listener " & $listener & ", pos " & $pos.x & " " & $pos.y & " " & $pos.z)
    0
  nbFmodSoundReleaseHook = proc (sound: pointer): int32 {.nimcall, raises: [].} =
    call("Sound::release", hx(sound))
    0
  nbFmodSoundGetTypeHook = proc (sound: pointer, soundType: var int32): int32 {.nimcall, raises: [].} =

    soundType = 8
    call("Sound::getFormat", hx(sound) & " -> type 8")
    0
  nbFmodSoundSetModeHook = proc (sound: pointer, mode: uint32): int32 {.nimcall, raises: [].} =
    call("Sound::setMode", hx(sound) & ", mode 0x" & toHex(mode, 8))
    0
  nbFmodSoundSet3DMinMaxDistanceHook = proc (sound: pointer, minDistance: float32, maxDistance: float32): int32 {.nimcall, raises: [].} =
    call("Sound::set3DMinMaxDistance", hx(sound) & ", min " & $minDistance & ", max " & $maxDistance)
    0
  nbFmodSoundGetNumSubSoundsHook = proc (sound: pointer, count: var int32): int32 {.nimcall, raises: [].} =

    count = 1
    call("Sound::getNumSubSounds", hx(sound) & " -> 1")
    0
  nbFmodSoundGetSubSoundHook = proc (sound: pointer, index: int32, subSound: var pointer): int32 {.nimcall, raises: [].} =
    subSound = cast[pointer](cast[uint](sound) + 1 + uint(index and 7))
    call("Sound::getSubSound", hx(sound) & ", index " & $index & " -> " & hx(subSound))
    0
  nbFmodChannelSetVolumeHook = proc (channel: pointer, volume: float32): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setVolume", hx(channel) & ", " & $volume)
    0
  nbFmodChannelSetPitchHook = proc (channel: pointer, pitch: float32): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setPitch", hx(channel) & ", " & $pitch)
    0
  nbFmodChannelSetPausedHook = proc (channel: pointer, paused: bool): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setPaused", hx(channel) & ", " & $paused)
    0
  nbFmodChannelSetMuteHook = proc (channel: pointer, muted: bool): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setMute", hx(channel) & ", " & $muted)
    0
  nbFmodChannelStopHook = proc (channel: pointer): int32 {.nimcall, raises: [].} =
    call("ChannelControl::stop", hx(channel))
    0
  nbFmodChannelSet3DAttributesHook = proc (channel: pointer, pos: Vec3, vel: Vec3): int32 {.nimcall, raises: [].} =
    call("ChannelControl::set3DAttributes", hx(channel) & ", pos " & $pos.x & " " & $pos.y & " " & $pos.z)
    0
  nbFmodChannelIsPlayingHook = proc (channel: pointer, playing: var bool): int32 {.nimcall, raises: [].} =

    playing = false
    call("ChannelControl::isPlaying", hx(channel) & " -> false")
    0
  nbFmodChannelGetDspClockHook = proc (channel: pointer, dspClock: ptr uint64, parentClock: ptr uint64): int32 {.nimcall, raises: [].} =
    if dspClock != nil:
      dspClock[] = 0
    if parentClock != nil:
      parentClock[] = 0
    call("ChannelControl::getDSPClock", hx(channel))
    0
  nbFmodChannelAddFadePointHook = proc (channel: pointer, dspClock: uint64, volume: float32): int32 {.nimcall, raises: [].} =
    call("ChannelControl::addFadePoint", hx(channel) & ", clock " & $dspClock & ", volume " & $volume)
    0
  nbFmodChannelSetDelayHook = proc (channel: pointer, startClock: uint64, endClock: uint64, stopChannels: bool): int32 {.nimcall, raises: [].} =
    call("ChannelControl::setDelay", hx(channel) & ", start " & $startClock & ", end " & $endClock & ", stop " & $stopChannels)
    0
