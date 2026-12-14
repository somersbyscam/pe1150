import api

proc construct(self: var LeveldbFilterBlockReader, a0: LeveldbFilterPolicy, a1: LeveldbSlice) {.impl: "leveldbfilterblockreader_construct".} =
  self.policy = a0
  self.data = nil
  self.offset = nil
  self.num = 0
  self.baseLg = 0
  let n = a1.size
  if n < 5:
    return
  self.baseLg = cast[uint32](int32(cast[int8](a1.data[n - 1])))
  let lastWord = ldbDecodeFixed32(ldbAt(a1.data, n - 5))
  if lastWord > n - 5:
    return
  self.data = a1.data
  self.offset = ldbAt(self.data, lastWord)
  self.num = (n - 5 - lastWord) div 4

proc keyMayMatch(self: var LeveldbFilterBlockReader, a0: uint64, a1: LeveldbSlice): bool {.impl: "leveldbfilterblockreader_keyMayMatch".} =
  let index = a0 shr (self.baseLg and 63)
  if index < uint64(self.num):
    let start = ldbDecodeFixed32(ldbAt(self.offset, uint32(index * 4)))
    let limit = ldbDecodeFixed32(ldbAt(self.offset, uint32(index * 4 + 4)))
    if start <= limit and limit <= uint32(ldbDiff(self.offset, self.data)):
      let filter = LeveldbSlice(data: ldbAt(self.data, start), size: limit - start)
      return self.policy.keyMayMatch(a1, filter)
    elif start == limit:
      return false
  true
