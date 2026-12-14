import api

proc getClockWise(T: typedesc[Facing], face: int8): int8 {.impl: "facing_getClockWise".} =
  case face
  of 2: 5
  of 3: 4
  of 4: 2
  of 5: 3
  else: 2

proc getCounterClockWise(T: typedesc[Facing], face: int8): int8 {.impl: "facing_getCounterClockWise".} =
  case face
  of 2: 4
  of 3: 5
  of 4: 3
  of 5: 2
  else: 2

proc getOpposite(T: typedesc[Facing], face: int8): int8 {.impl: "facing_getOpposite".} =
  const opposite = [1'i8, 0, 3, 2, 5, 4]
  if face >= 0 and face < 6: opposite[face] else: face
