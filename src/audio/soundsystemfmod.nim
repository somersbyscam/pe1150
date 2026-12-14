import api
import std/strutils

proc destruct(self: SoundSystemFMOD) {.impl: "soundsystemfmod_destruct".} =
  discard

proc playSound(self: SoundSystemFMOD, x: float32, y: float32, z: float32, volume: float32, pitch: float32, channel: var pointer, sound: var pointer) {.impl: "soundsystemfmod_playSound".} =
  let failed = fmodSystemPlaySound(self.system, sound, self.soundGroup, true, channel)
  if failed == 0:
    self.setPositionalAttributes(channel, sound, sound, x, y, z, volume)
    discard fmodChannelSetVolume(channel, volume)
    discard fmodChannelSetPitch(channel, pitch)
    discard fmodChannelSetPaused(channel, false)

proc getSubSound(self: SoundSystemFMOD, sound: var pointer, subSound: var pointer) {.impl: "soundsystemfmod_getSubSound".} =
  var count = 0'i32
  discard fmodSoundGetNumSubSounds(sound, count)
  if count > 0:
    discard fmodSoundGetSubSound(sound, 0, subSound)

proc handleLooping(self: SoundSystemFMOD, state: LoopingSoundState, channel: var pointer, sound: var pointer) {.impl: "soundsystemfmod_handleLooping".} =
  if feq(state.volume, 0'f32):
    if channel != nil:
      discard fmodChannelSetVolume(channel, 0'f32)
      channel = nil
  else:
    if channel == nil:
      var subSound = sound
      self.getSubSound(sound, subSound)
      discard fmodSoundSetMode(subSound, 2'u32)
      self.playSound(state.pos.x, state.pos.y, state.pos.z, state.volume, state.pitch, channel, subSound)
    self.setPositionalAttributes(channel, sound, sound, state.pos.x, state.pos.y, state.pos.z, state.volume)
    discard fmodChannelSetVolume(channel, state.volume)
    discard fmodChannelSetPitch(channel, state.pitch)

proc unregisterLoop(self: SoundSystemFMOD, loop: var SoundSystemFMODLoopInfo) {.impl: "soundsystemfmod_unregisterLoop".} =
  loop.state.volume = 0'f32
  loop.state.pitch = 0'f32
  self.handleLooping(loop.state, loop.channel, loop.sound)

proc construct(self: SoundSystemFMOD, resourceLoader: ResourceLoader, a1: string, a2: string) {.impl: "soundsystemfmod_construct".} =
  self.nextLoopId = 0
  self.initialized = false
  self.system = nil
  self.masterGroup = nil
  self.soundGroup = nil
  self.musicGroup = nil
  self.musicChannel = nil
  discard threadAtomicXchg8(addr self.lock, 0)
  self.currentMusicEvent = ""
  self.currentMusicName = ""
  self.resourceLoader = resourceLoader
  self.unkb8 = a1
  self.unkbc = a2

proc registerLoop(self: SoundSystemFMOD, name: string, eventName: string, callback: proc (a0: var LoopingSoundState) {.closure, raises: [].}): uint64 {.impl: "soundsystemfmod_registerLoop".} =
  threadSpinLock(addr self.lock)
  let sound = self.lookUpSoundByName(name)
  threadSpinUnlock(addr self.lock)
  var info = SoundSystemFMODLoopInfo(name: eventName, channel: nil, sound: sound, callback: callback)
  info.state = LoopingSoundState(pos: Vec3.ZERO, pitch: 1'f32, volume: 1'f32)
  self.nextLoopId = self.nextLoopId + 1
  info.id = self.nextLoopId
  if sound == nil:
    self.pendingLoops.emplace(name, info)
  else:
    callback(info.state)
    self.loops.add(info)
  info.id

proc lookUpSoundByName(self: SoundSystemFMOD, name: string): pointer {.impl: "soundsystemfmod_lookUpSoundByName".} =
  if name notin self.loadedSounds:
    return nil
  if self.system == nil or not self.initialized:
    return nil
  self.loadedSounds.getOrDefault(name)

proc unregisterLoop(self: SoundSystemFMOD, id: uint64) {.impl: "soundsystemfmod_unregisterLoopV2".} =
  for i in 0 ..< self.loops.len:
    if self.loops[i].id == id:
      self.loops[i].state.volume = 0'f32
      self.loops[i].state.pitch = 0'f32
      self.handleLooping(self.loops[i].state, self.loops[i].channel, self.loops[i].sound)
      self.loops.delete(i)
      break
  var node = self.pendingLoops.firstNode()
  while node != 0:
    if self.pendingLoops.nodeVal(node).id == id:
      self.pendingLoops.delNode(node)
      return
    node = self.pendingLoops.nextNode(node)

proc getSupportedExtensions(T: typedesc[SoundSystemFMOD]): seq[string] {.impl: "soundsystemfmod_getSupportedExtensions".} =
  @[".fsb", ".ogg", ".wav"]

proc setOutputDevice(self: SoundSystemFMOD, guid: var SoundSystemGUID) {.impl: "soundsystemfmod_setOutputDevice".} =
  if guid.data1 == 0:
    return
  var drivers = 0'i32
  discard fmodSystemGetNumDrivers(self.system, drivers)
  var i = 0'i32
  while i < drivers:
    var found = SoundSystemGUID()
    discard fmodSystemGetDriverInfo(self.system, i, 128, found)
    if guid.data1 == found.data1 and guid.data2 == found.data2 and guid.data3 == found.data3 and
        guid.data4 == found.data4:
      let failed = fmodSystemSetDriver(self.system, i)
      if failed == 0:
        discard fmodSystemSetOutput(self.system, 0)
      break
    inc i

proc preinit(self: SoundSystemFMOD): bool {.impl: "soundsystemfmod_preinit".} =
  let failed = fmodSystemCreate(self.system)
  var version = 0'u32
  if failed == 0:
    discard fmodSystemGetVersion(self.system, version)
    if version > 0x10606'u32:
      return true
  self.system = nil
  false

proc init(self: SoundSystemFMOD) {.impl: "soundsystemfmod_init".} =
  if self.system != nil:
    discard fmodSystemSetOutput(self.system, 0xf)
    var failed = fmodSystemInit(self.system, 0x20, 4'u32, nil)
    if failed == 0:
      discard fmodSystemSet3DSettings(self.system, 1'f32, 1'f32, 1'f32)
      failed = fmodSystemCreateChannelGroup(self.system, "Sound Channel Group", self.soundGroup)
      if failed == 0:
        failed = fmodSystemCreateChannelGroup(self.system, "Music Channel Group", self.musicGroup)
        if failed == 0:
          failed = fmodSystemGetMasterChannelGroup(self.system, self.masterGroup)
          if failed == 0:
            discard fmodChannelGroupAddGroup(self.masterGroup, self.soundGroup, true)
            discard fmodChannelGroupAddGroup(self.masterGroup, self.musicGroup, true)
            self.initialized = true

proc destroy(self: SoundSystemFMOD) {.impl: "soundsystemfmod_destroy".} =
  for sound in self.loadedSounds.values:
    discard fmodSoundRelease(sound)
  self.loadedSounds.clear()
  if self.system != nil:
    discard fmodSystemClose(self.system)
    discard fmodSystemRelease(self.system)
  self.system = nil
  self.initialized = false

proc unloadAll(self: SoundSystemFMOD) {.impl: "soundsystemfmod_unloadAll".} =
  for sound in self.loadedSounds.values:
    discard fmodSoundRelease(sound)
  self.loadedSounds.clear()

proc enable(self: SoundSystemFMOD, enabled: bool) {.impl: "soundsystemfmod_enable".} =
  if self.system != nil:
    if enabled:
      discard fmodSystemMixerResume(self.system)
      self.pauseMusic(false)
    else:
      self.pauseMusic(true)
      discard fmodSystemMixerSuspend(self.system)
  self.initialized = enabled

proc mute(self: SoundSystemFMOD, muted: bool) {.impl: "soundsystemfmod_mute".} =
  if self.masterGroup != nil and self.system != nil and self.initialized:
    discard fmodChannelSetMute(self.masterGroup, muted)

proc setListenerDirection(self: SoundSystemFMOD, forward: Vec3, up: Vec3) {.impl: "soundsystemfmod_setListenerDirection".} =
  self.listenerForward = forward
  self.listenerUp = up

proc setListenerPos(self: SoundSystemFMOD, x: float32, y: float32, z: float32) {.impl: "soundsystemfmod_setListenerPos".} =
  self.listenerPos = [x, y, z]

proc setListenerVelocity(self: SoundSystemFMOD, x: float32, y: float32, z: float32) {.impl: "soundsystemfmod_setListenerVelocity".} =
  self.listenerVelocity = [x, y, z]

proc setMusicVolume(self: SoundSystemFMOD, volume: float32) {.impl: "soundsystemfmod_setMusicVolume".} =
  if self.musicGroup != nil and self.system != nil and self.initialized:
    discard fmodChannelSetVolume(self.musicGroup, volume)

proc setSoundVolume(self: SoundSystemFMOD, volume: float32) {.impl: "soundsystemfmod_setSoundVolume".} =
  if self.soundGroup != nil and self.system != nil and self.initialized:
    discard fmodChannelSetVolume(self.soundGroup, volume)

proc createdSound(self: SoundSystemFMOD, name: string, sound: pointer): bool =
  var soundType = 0'i32
  discard fmodSoundGetType(sound, soundType)
  if soundType == 0xb or soundType == 0x15:
    discard fmodSoundRelease(sound)
    return false
  threadSpinLock(addr self.lock)
  discard self.unloadImpl(name)
  self.loadedSounds.emplace(name, sound)
  threadSpinUnlock(addr self.lock)
  true

proc load(self: SoundSystemFMOD, name: string, stream: bool, positional: bool, minDistance: float32): bool {.impl: "soundsystemfmod_load".} =
  if self.system == nil or not self.initialized:
    return false
  let extensions = SoundSystemFMOD.getSupportedExtensions()
  let location = ResourceLocation(path: name, fileSystem: ResourceFileSystem(0), unk8: "")
  var sound: pointer = nil
  if not stream:
    var data = ""
    if not self.resourceLoader.load(location, data, extensions):
      return false

    var failed = fmodSystemCreateSound(self.system, data, 0x8000a09'u32 + (if positional: 8'u32 else: 0'u32), uint32(data.len), sound)
    if failed != 0:
      return false
    if zfNe(minDistance, 0'f32):
      discard fmodSoundSet3DMinMaxDistance(sound, minDistance, 10000'f32)
      var count = 0'i32
      discard fmodSoundGetNumSubSounds(sound, count)
      var i = 0'i32
      while i < count:
        var sub: pointer = nil
        if fmodSoundGetSubSound(sound, i, sub) == 0:
          discard fmodSoundSet3DMinMaxDistance(sub, minDistance, 10000'f32)
        inc i
    return self.createdSound(name, sound)
  var path = ""
  if self.resourceLoader.isInStreamableLocation(location, extensions):
    path = McFile.cleanPath(self.resourceLoader.getPath(location, extensions))
  else:
    let slash = name.rfind('/')
    let directory = if slash >= 0: name.substr(0, slash) else: ""
    path = McFile.cleanPath(self.unkb8 & name)
    discard McFile.createFolder(self.unkb8 & directory)
    var data = ""
    discard self.resourceLoader.load(location, data, extensions)
    let file = stdioFopen(path, "wb")
    if file != nil:
      discard stdioFwrite(cast[pointer](cstring(data)), 1'u32, uint32(data.len), file)
      discard stdioFclose(file)
  var failed = fmodSystemCreateStream(self.system, path, 0x8000008'u32, sound)
  if failed != 0:
    path = self.unkbc & path
    failed = fmodSystemCreateStream(self.system, path, 0x8000008'u32, sound)
    if failed != 0:
      return false
  self.createdSound(name, sound)

proc unloadImpl(self: SoundSystemFMOD, a0: string): pointer {.impl: "soundsystemfmod_unloadImpl".} =
  if a0 in self.loadedSounds:
    let sound = self.loadedSounds.getOrDefault(a0)
    discard fmodSoundRelease(sound)
    self.loadedSounds.del(a0)
  nil

proc unload(self: SoundSystemFMOD, name: string) {.impl: "soundsystemfmod_unload".} =
  if self.system != nil and self.initialized:
    threadSpinLock(addr self.lock)
    discard self.unloadImpl(name)
    threadSpinUnlock(addr self.lock)

proc unloadAllExcept(self: SoundSystemFMOD, names: seq[string]) {.impl: "soundsystemfmod_unloadAllExcept".} =
  var kept: seq[(string, pointer)]
  for name in names:
    if name in self.loadedSounds:
      kept.add((name, self.loadedSounds.getOrDefault(name)))
      self.loadedSounds.del(name)
  for sound in self.loadedSounds.values:
    discard fmodSoundRelease(sound)
  self.loadedSounds.clear()
  if kept.len > self.loadedSounds.bucketCount:

    self.loadedSounds.reserve(max(kept.len + 1, 2 * self.loadedSounds.bucketCount))
  for entry in kept:
    self.loadedSounds.emplace(entry[0], entry[1])

proc stop(self: SoundSystemFMOD, name: string) {.impl: "soundsystemfmod_stop".} =
  if self.currentMusicEvent == name:
    self.stopMusic()
  var i = 0
  while i < self.playingSounds.len:
    if self.playingSounds[i].name == name:
      if self.playingSounds[i].channel != nil:
        discard fmodChannelStop(self.playingSounds[i].channel)
      self.playingSounds.delete(i)
    else:
      inc i
  i = 0
  while i < self.loops.len:
    if self.loops[i].name == name:
      self.loops[i].state.volume = 0'f32
      self.loops[i].state.pitch = 0'f32
      self.handleLooping(self.loops[i].state, self.loops[i].channel, self.loops[i].sound)
      self.loops.delete(i)
    else:
      inc i

proc stopAllSounds(self: SoundSystemFMOD) {.impl: "soundsystemfmod_stopAllSounds".} =
  self.stopMusic()
  for info in self.playingSounds:
    if info.channel != nil:
      discard fmodChannelStop(info.channel)
  self.playingSounds.setLen(0)
  for i in 0 ..< self.loops.len:
    self.loops[i].state.volume = 0'f32
    self.loops[i].state.pitch = 0'f32
    self.handleLooping(self.loops[i].state, self.loops[i].channel, self.loops[i].sound)
  self.loops.setLen(0)

proc playAt(self: SoundSystemFMOD, name: string, eventName: string, x: float32, y: float32, z: float32, volume: float32, pitch: float32) {.impl: "soundsystemfmod_playAt".} =
  var found: pointer = nil
  var sound: pointer = nil
  threadSpinLock(addr self.lock)
  if name in self.loadedSounds and self.system != nil and self.initialized:
    found = self.loadedSounds.getOrDefault(name)
    sound = found
  threadSpinUnlock(addr self.lock)
  if found != nil:
    var channel: pointer = nil
    self.getSubSound(found, sound)
    self.playSound(x, y, z, volume, pitch, channel, sound)
    self.playingSounds.add(SoundSystemFMODSoundInfo(name: eventName, channel: channel, sound: sound))

proc setPositionalAttributes(self: SoundSystemFMOD, channel: pointer, sound: pointer, subSound: pointer, x: float32, y: float32, z: float32, minDistance: float32) {.impl: "soundsystemfmod_setPositionalAttributes".} =
  discard fmodChannelSet3DAttributes(channel, Vec3(x: x, y: y, z: z), Vec3.ZERO)

proc playMusic(self: SoundSystemFMOD, eventName: string, name: string) {.impl: "soundsystemfmod_playMusic".} =
  threadSpinLock(addr self.lock)
  var sound: pointer = nil
  if name in self.loadedSounds and self.system != nil and self.initialized:
    sound = self.loadedSounds.getOrDefault(name)
  else:
    threadSpinUnlock(addr self.lock)
    return
  threadSpinUnlock(addr self.lock)
  if sound == nil:
    return
  self.stopMusic()
  let failed = fmodSystemPlaySound(self.system, sound, self.musicGroup, false, self.musicChannel)
  if failed == 0:
    self.currentMusicEvent = eventName
    self.currentMusicName = name

proc pauseMusic(self: SoundSystemFMOD, paused: bool) {.impl: "soundsystemfmod_pauseMusic".} =
  if self.musicChannel != nil and self.system != nil:
    discard fmodChannelSetPaused(self.musicChannel, paused)

proc stopMusic(self: SoundSystemFMOD) {.impl: "soundsystemfmod_stopMusic".} =
  if self.musicChannel != nil and self.system != nil and self.initialized:
    if self.isMusicChannelPlaying():
      discard fmodChannelStop(self.musicChannel)
      self.musicChannel = nil
      self.currentMusicEvent = ""
      self.currentMusicName = ""

proc fadeMusicOut(self: SoundSystemFMOD, seconds: float32) {.impl: "soundsystemfmod_fadeMusicOut".} =
  var sampleRate = 0'i32
  discard fmodSystemGetSoftwareFormat(self.system, sampleRate)
  var clock = 0'u64
  discard fmodChannelGetDspClock(self.musicChannel, nil, addr clock)
  discard fmodChannelAddFadePoint(self.musicChannel, clock, 1'f32)
  let ticks = ftoi(float32(sampleRate) * seconds)
  let endClock = clock + cast[uint64](int64(ticks))
  discard fmodChannelAddFadePoint(self.musicChannel, endClock, 0'f32)
  discard fmodChannelSetDelay(self.musicChannel, 0'u64, endClock, true)

proc isMusicChannelPlaying(self: SoundSystemFMOD): bool {.impl: "soundsystemfmod_isMusicChannelPlaying".} =
  var playing = false
  discard fmodChannelIsPlaying(self.musicChannel, playing)
  playing

proc isPlayingMusicEvent(self: SoundSystemFMOD, name: string): bool {.impl: "soundsystemfmod_isPlayingMusicEvent".} =
  if self.musicChannel == nil:
    return false
  if self.currentMusicEvent != name:
    return false
  if self.system == nil:
    return false
  self.isMusicChannelPlaying()

proc isPlayingMusic(self: SoundSystemFMOD, name: string): bool {.impl: "soundsystemfmod_isPlayingMusic".} =
  if self.musicChannel != nil and self.currentMusicName == name and self.system != nil:
    discard self.isMusicChannelPlaying()
  false

proc getCurrentlyPlayingMusicName(self: SoundSystemFMOD): string {.impl: "soundsystemfmod_getCurrentlyPlayingMusicName".} =
  self.currentMusicName

proc update(self: SoundSystemFMOD) {.impl: "soundsystemfmod_update".} =
  if self.system != nil and self.initialized:
    discard fmodSystemUpdate(self.system)
    self.updateListenerAttributes()
    self.updateUnloadedLoops()
    for i in 0 ..< self.loops.len:
      self.loops[i].callback(self.loops[i].state)
      self.handleLooping(self.loops[i].state, self.loops[i].channel, self.loops[i].sound)
    self.updateSounds()

proc updateUnloadedLoops(self: SoundSystemFMOD) {.impl: "soundsystemfmod_updateUnloadedLoops".} =
  threadSpinLock(addr self.lock)
  var node = self.pendingLoops.firstNode()
  while node != 0:
    let following = self.pendingLoops.nextNode(node)
    let sound = self.lookUpSoundByName(self.pendingLoops.nodeKey(node))
    if sound != nil:
      self.pendingLoops.nodeVal(node).sound = sound
      self.pendingLoops.nodeVal(node).callback(self.pendingLoops.nodeVal(node).state)
      self.loops.add(self.pendingLoops.nodeVal(node))
      self.pendingLoops.delNode(node)
    node = following
  threadSpinUnlock(addr self.lock)

proc updateLoops(self: SoundSystemFMOD) {.impl: "soundsystemfmod_updateLoops".} =
  for i in 0 ..< self.loops.len:
    self.loops[i].callback(self.loops[i].state)
    self.handleLooping(self.loops[i].state, self.loops[i].channel, self.loops[i].sound)

proc updateSounds(self: SoundSystemFMOD) {.impl: "soundsystemfmod_updateSounds".} =
  var i = 0
  while i < self.playingSounds.len:
    var playing = false
    discard fmodChannelIsPlaying(self.playingSounds[i].channel, playing)
    if playing:
      inc i
    else:
      self.playingSounds.delete(i)

proc updateListenerAttributes(self: SoundSystemFMOD) {.impl: "soundsystemfmod_updateListenerAttributes".} =
  discard fmodSystemSet3DListenerAttributes(self.system, 0, Vec3(x: self.listenerPos[0], y: self.listenerPos[1], z: self.listenerPos[2]),
    Vec3(x: self.listenerVelocity[0], y: self.listenerVelocity[1], z: self.listenerVelocity[2]), self.listenerForward, self.listenerUp)
