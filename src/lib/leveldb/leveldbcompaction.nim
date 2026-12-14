import api
import statushelpers

const
  kTargetFileSize = 2 * 1048576
  kMaxGrandParentOverlapBytes = 10'i64 * kTargetFileSize

proc construct(self: var LeveldbCompaction, level: int32) {.impl: "leveldbcompaction_construct".} =
  self.level = level
  self.maxOutputFileSize = kTargetFileSize
  self.inputVersion = nil
  self.edit.clear()
  self.grandparentIndex = 0
  self.seenKey = false
  self.overlappedBytes = 0
  for i in 0 ..< ldbNumLevels:
    self.levelPtrs[i] = 0

proc destruct(self: var LeveldbCompaction) {.impl: "leveldbcompaction_destruct".} =
  if self.inputVersion != nil:
    self.inputVersion[].unref()
  destruct(self.edit)

proc isTrivialMove(self: LeveldbCompaction): bool {.impl: "leveldbcompaction_isTrivialMove".} =
  self.inputs[0].len == 1 and self.inputs[1].len == 0 and
    totalFileSize(self.grandparents) <= kMaxGrandParentOverlapBytes

proc addInputDeletions(self: var LeveldbCompaction, edit: ptr LeveldbVersionEdit) {.impl: "leveldbcompaction_addInputDeletions".} =
  for which in 0 ..< 2:
    for i in 0 ..< self.inputs[which].len:
      edit.deletedFiles.incl((self.level + int32(which), self.inputs[which][i].number))

proc isBaseLevelForKey(self: var LeveldbCompaction, userKey: LeveldbSlice): bool {.impl: "leveldbcompaction_isBaseLevelForKey".} =
  let userCmp = self.inputVersion.vset.icmp.userComparator
  for lvl in self.level + 2 ..< ldbNumLevels:
    while self.levelPtrs[lvl] < uint32(self.inputVersion.files[lvl].len):
      let f = self.inputVersion.files[lvl][self.levelPtrs[lvl]]
      if cast[int32](userCmp.compare(userKey, f.largest.userKey())) <= 0:

        if cast[int32](userCmp.compare(userKey, f.smallest.userKey())) >= 0:

          return false
        break
      inc self.levelPtrs[lvl]
  true

proc shouldStopBefore(self: var LeveldbCompaction, internalKey: LeveldbSlice): bool {.impl: "leveldbcompaction_shouldStopBefore".} =
  let icmp = self.inputVersion.vset.icmp
  while self.grandparentIndex < uint32(self.grandparents.len) and
      cast[int32](icmp.compare(internalKey, self.grandparents[self.grandparentIndex].largest.encode())) > 0:
    if self.seenKey:
      self.overlappedBytes += cast[int64](self.grandparents[self.grandparentIndex].fileSize)
    inc self.grandparentIndex
  self.seenKey = true
  if self.overlappedBytes > kMaxGrandParentOverlapBytes:

    self.overlappedBytes = 0
    true
  else:
    false

proc releaseInputs(self: var LeveldbCompaction) {.impl: "leveldbcompaction_releaseInputs".} =
  if self.inputVersion != nil:
    self.inputVersion[].unref()
    self.inputVersion = nil
