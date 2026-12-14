import api

proc destruct(self: var ButtonChordTracker) {.impl: "buttonchordtracker_destruct".} =
  self.chordsByButton.clear()
  self.chordStates = @[]
  self.chordButtons = @[]
  self.activeChords = @[]

proc construct(self: var ButtonChordTracker, eventQueue: var InputEventQueue, nameRegistry: var NameRegistry) {.impl: "buttonchordtracker_construct".} =
  self.eventQueue = addr eventQueue
  self.nameRegistry = addr nameRegistry

proc setMapping(self: var ButtonChordTracker, mappings: seq[ChordButtonMapping]) {.impl: "buttonchordtracker_setMapping".} =
  self.chordsByButton.clear()
  self.chordStates.setLen(0)
  self.chordButtons.setLen(0)
  for mapping in mappings:
    let count = mapping.buttons.len
    if uint32(count - 2) < 0x1e'u32:
      self.chordStates.add 0'u32
      var ids: seq[int16]
      let nameId = self.nameRegistry[].getNameId(mapping.name)
      let index = int32(self.chordStates.len - 1)
      for i in 0 ..< mapping.buttons.len:
        let id = self.nameRegistry[].getNameId(mapping.buttons[i])
        let details = ButtonChordTrackerChordButtonDetails(
          bit: 1'u32 shl (uint32(i) and 0x1f),
          fullMask: (1'u32 shl (uint32(count) and 0x1f)) - 1'u32,
          chordNameId: nameId,
          stateIndex: index,
          buttonsIndex: index)
        self.chordsByButton.mgetOrPut(id, @[]).add details
        ids.add id
      stdSort(ids)
      self.chordButtons.add ids

proc trackButtonEvent(self: var ButtonChordTracker, buttonId: int16, state: ButtonState): int32 {.impl: "buttonchordtracker_trackButtonEvent".} =
  self.activeChords.setLen(0)
  result = 0
  if self.chordsByButton.contains(buttonId):
    let count = self.chordsByButton.getOrDefault(buttonId).len

    for n in countdown(count - 1, 0):
      let d = self.chordsByButton.getOrDefault(buttonId)[n]
      if (int32(state) and 0xff) == 1:
        result = 1
        let st = self.chordStates[d.stateIndex]
        if (d.fullMask and st) != d.fullMask:
          self.chordStates[d.stateIndex] = st or d.bit
          if (self.chordStates[d.stateIndex] and d.fullMask) == d.fullMask:
            self.activeChords.add d
            result = 2
      else:
        result = 1
        var st = self.chordStates[d.stateIndex]
        if cast[int32](st) >= 0 and (d.fullMask and st) == d.fullMask:
          self.eventQueue[].enqueueButton(d.chordNameId, ButtonState(0), false, FocusImpact(0), -1)
          st = self.chordStates[d.stateIndex]
          result = 2
        self.chordStates[d.stateIndex] = st and 0x7fffffff'u32
        self.chordStates[d.stateIndex] = self.chordStates[d.stateIndex] and not d.bit
  self.raiseLongestChordSequences()

proc raiseLongestChordSequences(self: var ButtonChordTracker) {.impl: "buttonchordtracker_raiseLongestChordSequences".} =
  let total = self.activeChords.len
  var i = 0
  while i < total:
    let a = self.activeChords[i]
    var subsumed = false
    for j in 0 ..< self.activeChords.len:
      let b = self.activeChords[j]
      if b != a:

        var p1 = 0
        var p2 = 0
        let r1 = self.chordButtons[b.buttonsIndex]
        let r2 = self.chordButtons[a.buttonsIndex]
        var failed = false
        while p1 != r1.len:
          if p2 == r2.len:
            break
          let v2 = r2[p2]
          let v1 = r1[p1]
          if v2 < v1:
            failed = true
            break
          inc p1
          if v1 >= v2:
            inc p2
        if not failed and p2 == r2.len:
          subsumed = true
          break
    if subsumed:
      self.chordStates[a.stateIndex] = self.chordStates[a.stateIndex] and 0x80000000'u32
    else:
      self.eventQueue[].enqueueButton(a.chordNameId, ButtonState(1), false, FocusImpact(0), -1)
    inc i
