import api

proc ldbStatusPrefix(code: int32): string =
  case code
  of 0: "OK"
  of 1: "NotFound: "
  of 2: "Corruption: "
  of 3: "Not implemented: "
  of 4: "Invalid argument: "
  of 5: "IO error: "
  else: "Unknown code(" & $code & "): "

proc copyState(T: typedesc[LevelDbStatus], a0: LeveldbBuf): LeveldbBuf {.impl: "leveldbstatus_copyState".} =
  var size: uint32
  copyMem(addr size, a0, 4)
  result = cast[LeveldbBuf](alloc(int(size) + 5))
  copyMem(result, a0, int(size) + 5)

proc construct(self: var LevelDbStatus, a0: LeveldbStatusCode, a1: LeveldbSlice, a2: LeveldbSlice) {.impl: "leveldbstatus_construct".} =
  let code = int32(cast[int8](uint8(cast[int32](a0) and 0xff)))
  var text = ldbStatusPrefix(code)
  text.add ldbToString(a1)
  if a2.size != 0:
    text.add ": "
    text.add ldbToString(a2)
  self = LevelDbStatus(failed: true, code: cast[int8](uint8(code and 0xff)), text: text)

proc toString(self: LevelDbStatus): string {.impl: "leveldbstatus_toString".} =
  if not self.failed:
    return "OK"
  self.text
