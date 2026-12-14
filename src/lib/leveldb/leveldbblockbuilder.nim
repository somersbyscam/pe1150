import api

proc construct(self: var LeveldbBlockBuilder, a0: ptr LeveldbOptions) {.impl: "leveldbblockbuilder_construct".} =
  self.options = a0
  self.buffer = ""
  self.restarts = @[0'u32]
  self.counter = 0
  self.finished = false
  self.lastKey = ""

proc reset(self: var LeveldbBlockBuilder) {.impl: "leveldbblockbuilder_reset".} =
  self.buffer.setLen(0)
  self.restarts.setLen(0)
  self.restarts.add 0
  self.counter = 0
  self.finished = false
  self.lastKey.setLen(0)

proc currentSizeEstimate(self: LeveldbBlockBuilder): uint32 {.impl: "leveldbblockbuilder_currentSizeEstimate".} =
  uint32(self.buffer.len) + uint32(self.restarts.len) * 4 + 4

proc finish(self: var LeveldbBlockBuilder): LeveldbSlice {.impl: "leveldbblockbuilder_finish".} =
  for i in 0 ..< self.restarts.len:
    Leveldb.putFixed32(addr self.buffer, self.restarts[i])
  Leveldb.putFixed32(addr self.buffer, uint32(self.restarts.len))
  self.finished = true
  ldbSlice(self.buffer)

proc add(self: var LeveldbBlockBuilder, a0: LeveldbSlice, a1: LeveldbSlice) {.impl: "leveldbblockbuilder_add".} =
  var shared = 0'u32
  if self.counter < self.options[].blockRestartInterval:
    let lastSize = uint32(self.lastKey.len)
    let minLength = if lastSize < a0.size: lastSize else: a0.size
    while shared < minLength and byte(self.lastKey[int(shared)]) == a0.data[shared]:
      inc shared
  else:
    self.restarts.add uint32(self.buffer.len)
    self.counter = 0
  let nonShared = a0.size - shared
  Leveldb.putVarint32(addr self.buffer, shared)
  Leveldb.putVarint32(addr self.buffer, nonShared)
  Leveldb.putVarint32(addr self.buffer, a1.size)
  ldbAppend(addr self.buffer, ldbAt(a0.data, shared), nonShared)
  ldbAppend(addr self.buffer, a1.data, a1.size)
  self.lastKey.setLen(int(shared))
  ldbAppend(addr self.lastKey, ldbAt(a0.data, shared), nonShared)
  inc self.counter
