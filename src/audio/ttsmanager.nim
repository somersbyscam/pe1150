import api

proc construct(self: var TTSManager) {.impl: "ttsmanager_construct".} =
  self.events = @[]
  self.current = nil

proc enqueueTTSEvent(self: var TTSManager, text: string) {.impl: "ttsmanager_enqueueTTSEvent".} =
  self.events.add newTTSEvent(text, TTSEventPriority(1))

proc removeTTSEvent(self: var TTSManager, text: string) {.impl: "ttsmanager_removeTTSEvent".} =
  let n = self.events.len
  if n == 0:
    return
  var first = 0
  while first < n and self.events[first].getText() != text:
    inc first
  var pos = first
  if first != n:
    for i in first + 1 ..< n:
      if self.events[i].getText() != text:
        self.events[pos] = self.events[i]
        self.events[i] = nil
        inc pos
  if pos + 1 != n:
    for j in pos + 1 ..< n:
      self.events[j - 1] = self.events[j]
      self.events[j] = nil
  self.events.setLen(n - 1)

proc clearAllTTSEvents(self: var TTSManager) {.impl: "ttsmanager_clearAllTTSEvents".} =
  self.events.setLen(0)
  AppPlatform.singleton().stopTextToSpeech()

proc ttsEventQueued(self: TTSManager): bool {.impl: "ttsmanager_ttsEventQueued".} =
  self.events.len != 0

proc getNextTTSEvent(self: var TTSManager): TTSEvent {.impl: "ttsmanager_getNextTTSEvent".} =
  result = self.events[0]
  self.events.delete(0)

proc tick(self: var TTSManager) {.impl: "ttsmanager_tick".} =
  if self.current != nil:
    if not AppPlatform.singleton().isTextToSpeechSpeaking():
      self.current = nil
  if self.events.len == 0:
    return
  if self.current != nil:

    if int32(self.current.getPriority()) <= int32(self.events[0].getPriority()):
      return
  let event = self.events[0]
  self.events.delete(0)
  if event.getText().len != 0:
    if AppPlatform.singleton().getTextToSpeechEnabled():
      var text = event.getText()
      AppPlatform.singleton().speakTextToSpeech(Util.removeAllColorCodes(text))
      self.current = event
