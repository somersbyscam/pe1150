import api
import audio/audioutil
import game/components/componentstypes

proc defaultSound(): Sound =
  Sound(name: "", minVolume: 1'f32, minPitch: 1'f32, maxVolume: 1'f32, maxPitch: 1'f32)

proc lookupSound(sounds: HashMap[int32, ref HashMap[int32, Sound]], key: int32, event: int32, found: var Sound): bool =
  let inner = sounds.getOrDefault(key)
  if inner != nil and event in inner[]:
    found = inner[].getOrDefault(event)
    return true
  false

proc destruct(self: SoundMapping) {.impl: "soundmapping_destruct".} =
  discard

proc construct(self: SoundMapping) {.impl: "soundmapping_construct".} =
  discard

proc construct(self: var SoundMappingEntityInteractiveSounds) {.impl: "soundmapping_constructV2".} =
  discard

proc newEventMap(): ref HashMap[int32, Sound] =
  new(result)
  result[] = initHashMap[int32, Sound](10)

proc init(self: SoundMapping, resourcePackManager: ResourcePackManager) {.impl: "soundmapping_init".} =
  var root = jsonNull()
  let strategy = newJsonMergeStrategy("sounds.json", root, nil)
  discard resourcePackManager.loadAllVersionsOf(ResourceLocation(path: "sounds.json", fileSystem: ResourceFileSystem(0), unk8: ""), strategy)
  self.loadEventSounds(root["individual_event_sounds"], self.eventSounds)
  self.loadBlockSounds(root["block_sounds"], self.blockSounds)
  self.loadEntitySounds(root["entity_sounds"], self.entitySounds)
  self.loadEntityInteractiveSounds(root["interactive_sounds"], self.entityInteractiveSounds.blockSounds,
    self.entityInteractiveSounds.entitySounds)

proc loadEventSounds(self: SoundMapping, json: JsonValue, sounds: var HashMap[int32, Sound]) {.impl: "soundmapping_loadEventSounds".} =
  sounds.clear()
  if json.isNull or not json.isObject:
    return
  var minVolume = -1'f32
  var maxVolume = -1'f32
  var minPitch = -1'f32
  var maxPitch = -1'f32
  discard JsonUtil.parseRange(json["volume"], minVolume, maxVolume)
  discard JsonUtil.parseRange(json["pitch"], minPitch, maxPitch)
  let events = json["events"]
  if not events.isNull and events.isObject:
    for name, value in jsonMembers(events):
      let kind = int32(GlobalScope.soundEventFromString(name))
      if kind != 0x6b:
        var sound: Sound
        construct(sound, value, "", minVolume, maxVolume, minPitch, maxPitch)
        sounds[kind] = sound

proc loadBlockSounds(self: SoundMapping, json: JsonValue, sounds: var HashMap[int32, ref HashMap[int32, Sound]]) {.impl: "soundmapping_loadBlockSounds".} =
  sounds.clear()
  if json.isNull or not json.isObject:
    return
  for name, value in jsonMembers(json):
    let blockType = int32(GlobalScope.blockSoundTypeFromString(name))
    if blockType != 0x10:
      let inner = newEventMap()
      self.loadEventSounds(value, inner[])
      sounds[blockType] = inner

proc loadEntitySounds(self: SoundMapping, json: JsonValue, sounds: var HashMap[int32, ref HashMap[int32, Sound]]) {.impl: "soundmapping_loadEntitySounds".} =
  sounds.clear()
  if json.isNull or not json.isObject:
    return
  let entities = json["entities"]
  if not entities.isNull and entities.isObject:
    for name, value in jsonMembers(entities):
      let entityType = int32(GlobalScope.entityTypeFromString(name))
      if entityType != 1:
        let inner = newEventMap()
        self.loadEventSounds(value, inner[])
        sounds[entityType] = inner
  let defaults = newEventMap()
  self.loadEventSounds(json["defaults"], defaults[])
  sounds[1] = defaults

proc newEventToSoundListMap(): EventToSoundListMap =
  EventToSoundListMap(sounds: initHashMap[int32, ref HashMap[int32, Sound]](10), minVolume: 1'f32, maxVolume: 1'f32,
    minPitch: 1'f32, maxPitch: 1'f32)

proc loadEntityInteractiveSounds(self: SoundMapping, json: JsonValue, blockSounds: var HashMap[int32, ref HashMap[int32, Sound]], entitySounds: var HashMap[int32, EventToSoundListMap]) {.impl: "soundmapping_loadEntityInteractiveSounds".} =
  blockSounds.clear()
  entitySounds.clear()
  if json.isNull or not json.isObject:
    return
  self.loadBlockSounds(json["block_sounds"], blockSounds)
  let entitySection = json["entity_sounds"]
  if not entitySection.isNull and entitySection.isObject:
    let entities = entitySection["entities"]
    if not entities.isNull and entities.isObject:
      for name, value in jsonMembers(entities):
        let entityType = int32(GlobalScope.entityTypeFromString(name))
        if entityType != 1:
          var list = newEventToSoundListMap()
          list.parse(value)
          entitySounds[entityType] = list
    var defaults = newEventToSoundListMap()
    defaults.parse(entitySection["defaults"])
    entitySounds[1] = defaults
proc getBlockSound(self: SoundMapping, sounds: HashMap[int32, ref HashMap[int32, Sound]], event: LevelSoundEvent, blockType: BlockSoundType): Sound {.impl: "soundmapping_getBlockSound".} =
  var found: Sound
  if lookupSound(sounds, int32(blockType), int32(event), found):
    return found
  if lookupSound(sounds, 0, 0x6a, found):
    return found
  defaultSound()

proc getBlockSound(self: SoundMapping, event: LevelSoundEvent, blockType: BlockSoundType): Sound {.impl: "soundmapping_getBlockSoundV2".} =
  self.getBlockSound(self.blockSounds, event, blockType)

proc getEntitySound(self: SoundMapping, event: LevelSoundEvent, entityType: EntityType): Sound {.impl: "soundmapping_getEntitySound".} =
  var found: Sound
  if lookupSound(self.entitySounds, int32(entityType), int32(event), found):
    return found
  if lookupSound(self.entitySounds, 1, int32(event), found):
    return found
  defaultSound()

proc getInteractiveSound(self: SoundMapping, event: LevelSoundEvent, entityType: EntityType, blockType: BlockSoundType, random: var Random): Sound {.impl: "soundmapping_getInteractiveSound".} =
  let blockSound = self.getBlockSound(self.entityInteractiveSounds.blockSounds, event, blockType)
  var entitySound = defaultSound()
  let entry = self.entityInteractiveSounds.entitySounds.findNode(int32(entityType))
  if entry != 0:
    entitySound = self.entityInteractiveSounds.entitySounds.nodeVal(entry).getSound(event, blockType)
  else:
    entitySound = self.getEntitySound(event, entityType)
  let name = if entitySound.name.len == 0: blockSound.name else: entitySound.name
  let blockVolume = pickBetween(random, blockSound.minVolume, blockSound.maxVolume)
  let entityVolume = pickBetween(random, entitySound.minVolume, entitySound.maxVolume)
  let blockPitch = pickBetween(random, blockSound.minPitch, blockSound.maxPitch)
  let entityPitch = pickBetween(random, entitySound.minPitch, entitySound.maxPitch)
  let volume = entityVolume * blockVolume
  let pitch = entityPitch * blockPitch
  Sound(name: name, minVolume: volume, minPitch: pitch, maxVolume: volume, maxPitch: pitch)

proc getEventSound(self: SoundMapping, event: LevelSoundEvent): Sound {.impl: "soundmapping_getEventSound".} =
  if int32(event) in self.eventSounds:
    return self.eventSounds.getOrDefault(int32(event))
  defaultSound()

proc getSound(self: SoundMapping, event: LevelSoundEvent, entityType: EntityType, blockType: BlockSoundType, random: var Random, a4: bool): Sound {.impl: "soundmapping_getSound".} =
  if int32(entityType) == 1 or int32(blockType) == 0x10:
    if int32(blockType) == 0x10:
      if int32(entityType) == 1:
        return self.getEventSound(event)
      let sound = self.getEntitySound(event, entityType)
      var pitch: float32
      if not a4:
        pitch = pickBetween(random, sound.minPitch, sound.maxPitch)
      else:
        let base = pickBetween(random, sound.minPitch, sound.maxPitch)
        pitch = base + 0.5'f32
      let volume = pickBetween(random, sound.minVolume, sound.maxVolume)
      return Sound(name: sound.name, minVolume: volume, minPitch: pitch, maxVolume: volume, maxPitch: pitch)
    return self.getBlockSound(self.blockSounds, event, blockType)
  self.getInteractiveSound(event, entityType, blockType, random)

proc destruct(self: var SoundMappingEntityInteractiveSounds) {.impl: "soundmapping_destructV2".} =
  discard
