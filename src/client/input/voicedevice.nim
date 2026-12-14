import api

proc construct(self: VoiceDevice) {.impl: "voicedevice_construct".} =
  self.events = @[]
  self.dictation = ""

proc destruct(self: VoiceDevice) {.impl: "voicedevice_destruct".} =
  self.events = @[]

proc voiceEventPresent(self: VoiceDevice): bool {.impl: "voicedevice_voiceEventPresent".} =
  self.events.len != 0

proc getNextVoiceEvent(self: VoiceDevice): int16 {.impl: "voicedevice_getNextVoiceEvent".} =
  if self.events.len == 0:
    return
  result = self.events[0]
  self.events.delete(0)

proc setDictation(self: VoiceDevice, text: string) {.impl: "voicedevice_setDictation".} =
  self.dictation = text
  self.addVoiceEvent(-1)

proc addVoiceEvent(self: VoiceDevice, event: int16) {.impl: "voicedevice_addVoiceEvent".} =
  self.events.add event

proc clearEvents(self: VoiceDevice) {.impl: "voicedevice_clearEvents".} =
  self.events.setLen(0)

proc getDictationStr(self: VoiceDevice): string {.impl: "voicedevice_getDictationStr".} =
  self.dictation
