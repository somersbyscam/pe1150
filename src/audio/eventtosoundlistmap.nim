import api
import audio/audioutil
import game/components/componentstypes

proc parse(self: var EventToSoundListMap, json: JsonValue) {.impl: "eventtosoundlistmap_parse".} =
  if json.isNull or not json.isObject:
    return
  discard JsonUtil.parseRange(json["volume"], self.minVolume, self.maxVolume)
  discard JsonUtil.parseRange(json["pitch"], self.minPitch, self.maxPitch)
  let events = json["events"]
  if not events.isNull and events.isObject:
    for eventName, blocks in jsonMembers(events):
      let kind = int32(GlobalScope.soundEventFromString(eventName))
      if kind != 0x6b:
        let inner = new(HashMap[int32, Sound])
        inner[] = initHashMap[int32, Sound](10)
        for blockName, value in jsonMembers(blocks):
          let blockType = int32(GlobalScope.blockSoundTypeFromString(blockName))
          if blockType != 0x10:
            var sound: Sound
            construct(sound, value, "", self.minVolume, self.maxVolume, self.minPitch, self.maxPitch)
            inner[][blockType] = sound
        self.sounds[kind] = inner

proc getSound(self: EventToSoundListMap, event: LevelSoundEvent, blockType: BlockSoundType): Sound {.impl: "eventtosoundlistmap_getSound".} =
  let byBlock = self.sounds.getOrDefault(int32(event))
  if byBlock != nil:
    if int32(blockType) in byBlock[]:
      return byBlock[].getOrDefault(int32(blockType))
    if 0xf'i32 in byBlock[]:
      return byBlock[].getOrDefault(0xf)
  Sound(name: "", minVolume: self.minVolume, minPitch: self.minPitch, maxVolume: self.maxVolume, maxPitch: self.maxPitch)
