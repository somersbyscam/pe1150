import api

const maxPointers = 12

proc clampPointer(id: int32): int =
  if id < 0: 0 elif id < maxPointers: int(id) else: maxPointers - 1

proc feed(T: typedesc[Multitouch], action: char, data: char, x: int16, y: int16, pointerId: int32) {.impl: "multitouch_feed".} =
  let id = if pointerId < 12: pointerId else: 11
  var a: MouseAction
  construct(a, action, data, x, y, id)
  Multitouch.inputs.add a
  if id >= 0:
    Multitouch.pointers[id].feed(action, data, x, y)
    if cast[int8](action) > 0:
      if data == '\0':
        Multitouch.wasReleased[id] = true
        Multitouch.wasReleasedThisUpdate[id] = true
      elif data == '\1':
        Multitouch.wasPressed[id] = true
        Multitouch.wasPressedThisUpdate[id] = true
        Multitouch.wasEdgeTouch[id] = false

proc isPointerDown(T: typedesc[Multitouch], pointerId: int32): bool {.impl: "multitouch_isPointerDown".} =
  Multitouch.pointers[clampPointer(pointerId)].isButtonDown(1)

proc getFirstActivePointerIdEx(T: typedesc[Multitouch]): int32 {.impl: "multitouch_getFirstActivePointerIdEx".} =
  for i in 0 ..< maxPointers:
    if Multitouch.pointers[i].isButtonDown(1):
      return int32(i)
  for i in 0 ..< maxPointers:
    if Multitouch.wasReleased[i]:
      return int32(i)
  -1

proc getFirstActivePointerIdExThisUpdate(T: typedesc[Multitouch]): int32 {.impl: "multitouch_getFirstActivePointerIdExThisUpdate".} =
  for i in 0 ..< maxPointers:
    if Multitouch.pointers[i].isButtonDown(1):
      return int32(i)
  for i in 0 ..< maxPointers:
    if Multitouch.wasReleasedThisUpdate[i]:
      return int32(i)
  -1

proc getActivePointerIds(T: typedesc[Multitouch], ids: var ptr UncheckedArray[int32]): int32 {.impl: "multitouch_getActivePointerIds".} =
  ids = cast[ptr UncheckedArray[int32]](addr Multitouch.activePointerList[0])
  Multitouch.activePointerCount

proc getActivePointerIdsThisUpdate(T: typedesc[Multitouch], ids: var ptr UncheckedArray[int32]): int32 {.impl: "multitouch_getActivePointerIdsThisUpdate".} =
  ids = cast[ptr UncheckedArray[int32]](addr Multitouch.activePointerThisUpdateList[0])
  Multitouch.activePointerThisUpdateCount

proc commit(T: typedesc[Multitouch]) {.impl: "multitouch_commit".} =
  Multitouch.activePointerCount = 0
  Multitouch.activePointerThisUpdateCount = 0
  for i in 0 ..< maxPointers:
    let down = Multitouch.pointers[i].isButtonDown(1)
    if down:
      Multitouch.activePointerList[Multitouch.activePointerCount] = int32(i)
      inc Multitouch.activePointerCount
    if down or Multitouch.wasReleased[i]:
      Multitouch.activePointerThisUpdateList[Multitouch.activePointerThisUpdateCount] = int32(i)
      inc Multitouch.activePointerThisUpdateCount

proc reset(T: typedesc[Multitouch]) {.impl: "multitouch_reset".} =
  Multitouch.inputs.setLen(0)
  Multitouch.index = -1
  for i in 0 ..< maxPointers:
    Multitouch.pointers[i].reset()
    Multitouch.wasPressed[i] = false
    Multitouch.wasReleased[i] = false

proc resetThisUpdate(T: typedesc[Multitouch]) {.impl: "multitouch_resetThisUpdate".} =
  for i in 0 ..< maxPointers:
    Multitouch.wasPressedThisUpdate[i] = false
    Multitouch.wasReleasedThisUpdate[i] = false

proc next(T: typedesc[Multitouch]): bool {.impl: "multitouch_next".} =
  result = Multitouch.index + 1 < int32(Multitouch.inputs.len)
  if result:
    inc Multitouch.index

proc isPressed(T: typedesc[Multitouch], pointerId: int32): bool {.impl: "multitouch_isPressed".} =
  Multitouch.wasPressed[clampPointer(pointerId)]

proc isReleased(T: typedesc[Multitouch], pointerId: int32): bool {.impl: "multitouch_isReleased".} =
  Multitouch.wasReleased[clampPointer(pointerId)]

proc isEdgeTouch(T: typedesc[Multitouch], pointerId: int32): bool {.impl: "multitouch_isEdgeTouch".} =
  Multitouch.wasEdgeTouch[clampPointer(pointerId)]

proc isPressedThisUpdate(T: typedesc[Multitouch], pointerId: int32): bool {.impl: "multitouch_isPressedThisUpdate".} =
  Multitouch.wasPressedThisUpdate[clampPointer(pointerId)]

proc isReleasedThisUpdate(T: typedesc[Multitouch], pointerId: int32): bool {.impl: "multitouch_isReleasedThisUpdate".} =
  Multitouch.wasReleasedThisUpdate[clampPointer(pointerId)]
