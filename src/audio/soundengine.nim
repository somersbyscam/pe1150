import api
import gamemath
import game/components/componentstypes

proc construct(self: SoundEngine, options: Options, guid: var SoundSystemGUID, resourcePackManager: ResourcePackManager, loadManager: var ResourceLoadManager) {.impl: "soundengine_construct".} =
  let self {.cursor.} = self
  self.soundSystem = newSoundSystemFMOD(resourcePackManager, AppPlatform.singleton().getTempPath() & "/temp_sounds/",
    AppPlatform.singleton().getDataUrl())
  self.unkc4 = @[]
  self.unkd0 = nil
  self.soundRepository = SoundRepository(mutex: 0, events: initHashMap[string, SoundEvent](10))
  self.options = options
  self.resourcePackManager = resourcePackManager
  self.muted = false
  self.musicFading = false
  self.unkfe = false
  self.soundMapping = newSoundMapping()
  self.resourceLoadManager = addr loadManager
  self.lowMemoryDevice = AppPlatform.singleton().isLowMemoryDevice()
  if self.soundSystem.preinit():
    SoundSystemFMOD_setOutputDevice(self.soundSystem, guid)
    self.soundSystem.init()
    let soundOption {.cursor.} = Options.mOptions[OptionID(0x2c)]
    let owner = cast[pointer](self)
    soundOption.registerObserver(owner, proc () {.closure, raises: [].} =
      SoundSystemFMOD_setSoundVolume(self.soundSystem, soundOption.getFloat()))
    let musicOption {.cursor.} = Options.mOptions[OptionID(0x2d)]
    musicOption.registerObserver(owner, proc () {.closure, raises: [].} =
      SoundSystemFMOD_setMusicVolume(self.soundSystem, musicOption.getFloat()))
    SoundSystemFMOD_setSoundVolume(self.soundSystem, self.options.getSound())
    SoundSystemFMOD_setMusicVolume(self.soundSystem, self.options.getMusic())

proc destruct(self: SoundEngine) {.impl: "soundengine_destruct".} =
  self.options.unregisterObserver(cast[pointer](self))
  self.soundRepository.events.clear()
  self.unkc4 = @[]
proc mute(self: SoundEngine) {.impl: "soundengine_mute".} =
  self.muted = true
  SoundSystemFMOD_mute(self.soundSystem, true)

proc unMute(self: SoundEngine) {.impl: "soundengine_unMute".} =
  self.muted = false
  SoundSystemFMOD_mute(self.soundSystem, false)

proc enable(self: SoundEngine, enabled: bool) {.impl: "soundengine_enable".} =
  SoundSystemFMOD_enable(self.soundSystem, enabled)

proc update(self: SoundEngine, listener: Entity, alpha: float32) {.impl: "soundengine_update".} =
  var vx, vy, vz: float32
  if listener == nil:
    SoundSystemFMOD_setListenerDirection(self.soundSystem, Vec3.NEG_UNIT_Z, Vec3.UNIT_Y)
    SoundSystemFMOD_setListenerPos(self.soundSystem, 0'f32, 0'f32, 0'f32)
  else:
    let pos = listener.getInterpolatedPosition2(alpha)
    let velocity = listener.getVelocity()
    let scale = Math.mSinScale
    let a = Math.DEGRAD * listener.rot.x * scale
    let b = listener.rot.y * Math.DEGRAD * scale
    let quarter = 16384'f32
    let sinA = Math.mSin[int(ftoi(a) and 0xffff)]
    let cosA = Math.mSin[int(ftoi(a + quarter) and 0xffff)]
    let sinB = Math.mSin[int(ftoi(b) and 0xffff)]
    let cosB = Math.mSin[int(ftoi(b + quarter) and 0xffff)]
    let negSinA = -sinA
    let fx = sinB * cosA
    let fz = cosB * cosA
    let ux = sinB * negSinA
    let uz = cosB * sinA
    let epsilon = cast[float32](0x38d1b717'u32)
    let forwardLength = sqrt(fz * fz + sinA * sinA + fx * fx)
    var forward = Vec3.ZERO
    if forwardLength >= epsilon:
      let inverse = 1'f32 / forwardLength
      forward = Vec3(x: -fx * inverse, y: negSinA * inverse, z: fz * inverse)
    let upLength = sqrt(uz * uz + cosA * cosA + ux * ux)
    var up = Vec3.ZERO
    if upLength >= epsilon:
      let inverse = 1'f32 / upLength
      up = Vec3(x: ux * inverse, y: cosA * inverse, z: uz * inverse)
    SoundSystemFMOD_setListenerDirection(self.soundSystem, forward, up)
    SoundSystemFMOD_setListenerPos(self.soundSystem, pos.x, pos.y, pos.z)
    vx = velocity.x
    vy = velocity.y
    vz = velocity.z
  SoundSystemFMOD_setListenerVelocity(self.soundSystem, vx, vy, vz)
  if self.musicFading and not self.soundSystem.isMusicChannelPlaying():
    self.musicFading = false
    self.soundSystem.stopMusic()
    let playing = self.soundSystem.getCurrentlyPlayingMusicName()
    if self.unkfe:
      SoundSystemFMOD_unload(self.soundSystem, playing)
    self.unkfe = false
    if self.unkd0 != nil:
      let item = self.unkd0
      item[].setLoaded(SoundSystemFMOD_load(self.soundSystem, item[].getSoundName(), item[].isStream(), item[].is3D(), item[].getMinDistance()))
      threadAtomicStorePtr(addr self.unkd0, nil)
  self.soundSystem.update()
proc loadSoundItem(self: SoundEngine, item: var SoundItem) {.impl: "soundengine_loadSoundItem".} =
  item.setLoaded(SoundSystemFMOD_load(self.soundSystem, item.getSoundName(), item.isStream(), item.is3D(), item.getMinDistance()))

proc clampVolume(volume: float32): float32 =
  if 1'f32 < volume: 1'f32 else: maxss(volume, 0'f32)

proc defaultSoundItem(): SoundItem =
  SoundItem(loaded: false, soundName: "", volume: 1'f32, minDistance: 0'f32, stream: false, positional: true)

proc play(self: SoundEngine, name: string, pos: Vec3, volume: float32, pitch: float32) {.impl: "soundengine_play".} =
  if not self.muted:
    let clamped = clampVolume(volume)
    if 0'f32 < clamped:
      var item = defaultSoundItem()
      if self.soundRepository.get(name, item):
        self.soundSystem.playAt(item.getSoundName(), name, pos.x, pos.y, pos.z, clamped * item.getVolume(), pitch)

proc stop(self: SoundEngine, name: string) {.impl: "soundengine_stop".} =
  self.soundSystem.stop(name)

proc stopAllSounds(self: SoundEngine) {.impl: "soundengine_stopAllSounds".} =
  self.soundSystem.stopAllSounds()

proc playUI(self: SoundEngine, name: string, volume: float32, pitch: float32) {.impl: "soundengine_playUI".} =
  if not self.muted:
    let clamped = clampVolume(volume)
    if 0'f32 < clamped:
      var item = defaultSoundItem()
      if self.soundRepository.get(name, item):
        self.soundSystem.playAt(item.getSoundName(), name, 0'f32, 0'f32, 0'f32, clamped * item.getVolume(), pitch)

proc playMusic(self: SoundEngine, name: string) {.impl: "soundengine_playMusic".} =
  var item = defaultSoundItem()
  if self.soundRepository.get(name, item):
    SoundSystemFMOD_setMusicVolume(self.soundSystem, self.options.getMusic())
    self.soundSystem.playMusic(name, item.getSoundName())

proc isPlayingMusicEvent(self: SoundEngine, name: string): bool {.impl: "soundengine_isPlayingMusicEvent".} =
  self.soundSystem.isPlayingMusicEvent(name)

proc isPlayingMusic(self: SoundEngine, name: string): bool {.impl: "soundengine_isPlayingMusic".} =
  self.soundSystem.isPlayingMusic(name)

proc fadeToStopMusic(self: SoundEngine) {.impl: "soundengine_fadeToStopMusic".} =
  if not self.musicFading:
    self.musicFading = true
    self.soundSystem.fadeMusicOut(3.0'f32)

proc stopMusic(self: SoundEngine) {.impl: "soundengine_stopMusic".} =
  self.soundSystem.stopMusic()

proc registerLoop(self: SoundEngine, name: string, callback: proc (a0: var LoopingSoundState) {.closure, raises: [].}): uint64 {.impl: "soundengine_registerLoop".} =
  var item = defaultSoundItem()
  if not self.soundRepository.get(name, item):
    return high(uint64)
  self.soundSystem.registerLoop(item.getSoundName(), name, callback)

proc unregisterLoop(self: SoundEngine, id: uint64) {.impl: "soundengine_unregisterLoop".} =
  self.soundSystem.unregisterLoop(id)

proc loadEventItems(self: SoundEngine, event: SoundEvent, musicName: string) =
  let isMusic = Util.compareNoCase("music", event.name)
  for i in 0 ..< event.sounds.len:
    if isMusic and event.sounds[i].getSoundName() == musicName:
      threadAtomicStorePtr(addr self.unkd0, addr event.sounds[i])
    else:
      event.sounds[i].setLoaded(self.soundSystem.load(event.sounds[i].getSoundName(), event.sounds[i].isStream(),
        event.sounds[i].is3D(), event.sounds[i].getMinDistance()))

proc queueEventLoad(self: SoundEngine, event: SoundEvent, musicName: string) =
  let self {.cursor.} = self
  self.resourceLoadManager[].loadResource(ResourceLoadType(2), ResourceLoadType(0),
    proc () {.closure, raises: [].} =
      self.loadEventItems(event, musicName),
    proc () {.closure, raises: [].} =
      event.refreshLoadedSoundLookup())

proc load(self: SoundEngine, asyncLoad: bool) {.impl: "soundengine_load".} =
  let self {.cursor.} = self
  self.soundRepository.clearEventMap()
  self.soundMapping.init(self.resourcePackManager)
  self.unkc4.setLen(0)
  threadAtomicStorePtr(addr self.unkd0, nil)
  let musicName = self.soundSystem.getCurrentlyPlayingMusicName()
  if musicName.len == 0:
    self.soundSystem.unloadAll()
  else:
    self.soundSystem.unloadAllExcept(@[musicName])
    self.fadeToStopMusic()
    self.unkfe = true
  var root = jsonNull()
  let strategy = newJsonMergeStrategy("sounds/sound_definitions.json", root,
    proc (a0: var JsonValue, a1: JsonValue): bool {.closure, raises: [].} =
      if a1.isMember("replace") and a1["replace"].asBool(false):
        assign(a0, a1)
        return true
      false)
  discard self.resourcePackManager.loadAllVersionsOf(ResourceLocation(path: "sounds/sound_definitions.json", fileSystem: ResourceFileSystem(0), unk8: ""), strategy)
  if not root.isNull:
    for name, definition in jsonMembers(root):
      let category = definition["category"]
      let categoryName = if category.isString: category.asString("") else: ""
      let isUi = Util.compareNoCase("ui", categoryName)
      let isMusic = Util.compareNoCase("music", categoryName)
      let minDistanceValue = definition["min_distance"]
      let minDistance = if minDistanceValue.isDouble: minDistanceValue.asFloat(0'f32) else: 0'f32
      let event = SoundEvent(flag: isMusic or isUi, name: categoryName)
      for entry in definition["sounds"]:
        if entry.isString:
          event.sounds.add(SoundItem(loaded: false, soundName: entry.asString(""), volume: 1'f32,
            minDistance: minDistance, stream: false, positional: not isUi))
        elif entry.isObject:
          let volume = entry["volume"]
          let stream = entry["stream"]
          event.sounds.add(SoundItem(loaded: false, soundName: entry["name"].asString(""),
            volume: if volume.isNull: 1'f32 else: volume.asFloat(0'f32), minDistance: minDistance,
            stream: if stream.isNull: false else: stream.asBool(false), positional: not isUi))
        if self.lowMemoryDevice:
          break
      self.soundRepository.add(name, event)
  for event in self.soundRepository.events.values:
    if asyncLoad:
      self.queueEventLoad(event, musicName)
    elif event.flag:
      self.loadEventItems(event, musicName)
      event.refreshLoadedSoundLookup()
proc unloadMusic(self: SoundEngine) {.impl: "soundengine_unloadMusic".} =
  self.soundSystem.stopMusic()
  for event in self.soundRepository.events.values:
    if Util.compareNoCase("music", event.name):
      for item in event.sounds.mitems:
        SoundSystemFMOD_unload(self.soundSystem, item.getSoundName())
        item.setLoaded(false)
      event.refreshLoadedSoundLookup()
proc reloadMusic(self: SoundEngine) {.impl: "soundengine_reloadMusic".} =
  self.soundSystem.stopMusic()
  self.resourcePackManager.onVanillaPackDownloadComplete()

proc getSounds(self: SoundEngine): SoundMapping {.impl: "soundengine_getSounds".} =
  self.soundMapping
