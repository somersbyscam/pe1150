import api

proc destruct(self: var LeveldbFilterBlockBuilder) {.impl: "leveldbfilterblockbuilder_destruct".} =
  self = LeveldbFilterBlockBuilder()

proc construct(self: var LeveldbFilterBlockBuilder, a0: LeveldbFilterPolicy) {.impl: "leveldbfilterblockbuilder_construct".} =
  self = LeveldbFilterBlockBuilder(policy: a0)

proc startBlock(self: var LeveldbFilterBlockBuilder, a0: uint64) {.impl: "leveldbfilterblockbuilder_startBlock".} =
  let filterIndex = a0 div 2048
  while filterIndex > uint64(self.filterOffsets.len):
    self.generateFilter()

proc generateFilter(self: var LeveldbFilterBlockBuilder) {.impl: "leveldbfilterblockbuilder_generateFilter".} =
  let numKeys = self.start.len
  if numKeys == 0:
    self.filterOffsets.add uint32(self.result.len)
    return
  self.start.add uint32(self.keys.len)
  self.tmpKeys.setLen(numKeys)
  for i in 0 ..< numKeys:
    let base = if self.keys.len > 0: cast[LeveldbBuf](addr self.keys[0]) else: nil
    let length = self.start[i + 1] - self.start[i]
    self.tmpKeys[i] = LeveldbSlice(data: ldbAt(base, self.start[i]), size: length)
  self.filterOffsets.add uint32(self.result.len)
  self.policy.createFilter(cast[ptr UncheckedArray[LeveldbSlice]](addr self.tmpKeys[0]), int32(numKeys), addr self.result)
  self.tmpKeys.setLen(0)
  self.keys.setLen(0)
  self.start.setLen(0)

proc addKey(self: var LeveldbFilterBlockBuilder, a0: LeveldbSlice) {.impl: "leveldbfilterblockbuilder_addKey".} =
  self.start.add uint32(self.keys.len)
  ldbAppend(addr self.keys, a0.data, a0.size)

proc finish(self: var LeveldbFilterBlockBuilder): LeveldbSlice {.impl: "leveldbfilterblockbuilder_finish".} =
  if self.start.len != 0:
    self.generateFilter()
  let arrayOffset = uint32(self.result.len)
  for i in 0 ..< self.filterOffsets.len:
    Leveldb.putFixed32(addr self.result, self.filterOffsets[i])
  Leveldb.putFixed32(addr self.result, arrayOffset)
  self.result.add char(11)
  ldbSlice(self.result)
