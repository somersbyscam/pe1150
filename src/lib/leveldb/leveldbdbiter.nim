import api
import statushelpers

const
  kForward = 0'i32
  kReverse = 1'i32

proc randomPeriod(self: LeveldbDBIter): int32 =
  int32(randomNext(self.rnd) mod (2 * 1048576))

proc clearSavedValue(self: LeveldbDBIter) =
  self.savedValue.setLen(0)

proc newDBIterator(T: typedesc[Leveldb], db: LeveldbDBImpl, userKeyComparator: LeveldbComparator, internalIter: LeveldbIterator, sequence: uint64, seed: uint32): LeveldbIterator {.impl: "leveldbdbiter_newDBIterator".} =
  let it = LeveldbDBIter()
  construct(LeveldbIterator(it))
  it.db = db
  it.userComparator = userKeyComparator
  it.iter = internalIter
  it.sequence = sequence
  it.direction = kForward
  it.validField = false

  it.rnd = seed and 0x7fffffff'u32
  if it.rnd == 0 or it.rnd == 2147483647'u32:
    it.rnd = 1
  it.bytesCounter = it.randomPeriod()
  it

proc destruct(self: LeveldbDBIter) {.impl: "leveldbdbiter_destruct".} =
  if self.iter != nil:
    self.iter.destruct()
  LeveldbIterator_destruct(self)

proc valid(self: LeveldbDBIter): bool {.impl: "leveldbdbiter_valid".} =
  self.validField

proc seekToFirst(self: LeveldbDBIter) {.impl: "leveldbdbiter_seekToFirst".} =
  self.direction = kForward
  self.clearSavedValue()
  self.iter.seekToFirst()
  if self.iter.valid():
    self.findNextUserEntry(false, addr self.savedKey)
  else:
    self.validField = false

proc seekToLast(self: LeveldbDBIter) {.impl: "leveldbdbiter_seekToLast".} =
  self.direction = kReverse
  self.clearSavedValue()
  self.iter.seekToLast()
  self.findPrevUserEntry()

proc seek(self: LeveldbDBIter, target: LeveldbSlice) {.impl: "leveldbdbiter_seek".} =
  self.direction = kForward
  self.clearSavedValue()
  self.savedKey.setLen(0)
  Leveldb.appendInternalKey(addr self.savedKey,
    LeveldbParsedInternalKey(userKey: target, sequence: self.sequence, kind: ldbTypeValue))
  self.iter.seek(ldbSlice(self.savedKey))
  if self.iter.valid():
    self.findNextUserEntry(false, addr self.savedKey)
  else:
    self.validField = false

proc next(self: LeveldbDBIter) {.impl: "leveldbdbiter_next".} =
  if self.direction == kReverse:
    self.direction = kForward

    if not self.iter.valid():
      self.iter.seekToFirst()
    else:
      self.iter.next()
    if not self.iter.valid():
      self.validField = false
      self.savedKey.setLen(0)
      return

  else:

    let k = ldbExtractUserKey(self.iter.key())
    self.savedKey.assign(k.data, k.size)
  self.findNextUserEntry(true, addr self.savedKey)

proc prev(self: LeveldbDBIter) {.impl: "leveldbdbiter_prev".} =
  if self.direction == kForward:

    let k = ldbExtractUserKey(self.iter.key())
    self.savedKey.assign(k.data, k.size)
    while true:
      self.iter.prev()
      if not self.iter.valid():
        self.validField = false
        self.savedKey.setLen(0)
        self.clearSavedValue()
        return
      if cast[int32](self.userComparator.compare(ldbExtractUserKey(self.iter.key()), ldbSlice(self.savedKey))) < 0:
        break
    self.direction = kReverse
  self.findPrevUserEntry()

proc key(self: LeveldbDBIter): LeveldbSlice {.impl: "leveldbdbiter_key".} =
  if self.direction == kForward: ldbExtractUserKey(self.iter.key()) else: ldbSlice(self.savedKey)

proc value(self: LeveldbDBIter): LeveldbSlice {.impl: "leveldbdbiter_value".} =
  if self.direction == kForward: self.iter.value() else: ldbSlice(self.savedValue)

proc status(self: LeveldbDBIter): LevelDbStatus {.impl: "leveldbdbiter_status".} =
  if self.statusField.ok:
    self.iter.status()
  else:
    self.statusField

proc findNextUserEntry(self: LeveldbDBIter, skipping: bool, skip: ptr string) {.impl: "leveldbdbiter_findNextUserEntry".} =
  var skipping = skipping
  while true:
    var ikey = LeveldbParsedInternalKey(userKey: LeveldbSlice())
    if self.parseKey(addr ikey) and ikey.sequence <= self.sequence:
      case int32(ikey.kind)
      of 0:

        skip[].assign(ikey.userKey.data, ikey.userKey.size)
        skipping = true
      of 1:
        if skipping and cast[int32](self.userComparator.compare(ikey.userKey, ldbSlice(skip[]))) <= 0:
          discard
        else:
          self.validField = true
          self.savedKey.setLen(0)
          return
      else:
        discard
    self.iter.next()
    if not self.iter.valid():
      break
  self.savedKey.setLen(0)
  self.validField = false

proc parseKey(self: LeveldbDBIter, ikey: ptr LeveldbParsedInternalKey): bool {.impl: "leveldbdbiter_parseKey".} =
  let k = self.iter.key()
  let n = cast[int32](k.size + self.iter.value().size)
  self.bytesCounter -= n
  while self.bytesCounter < 0:
    self.bytesCounter += self.randomPeriod()
    self.db.recordReadSample(k)
  if not ldbParseInternalKey(k, ikey[]):
    self.statusField = statusCorruption(ldbSlice("corrupted internal key in DBIter"))
    false
  else:
    true

proc findPrevUserEntry(self: LeveldbDBIter) {.impl: "leveldbdbiter_findPrevUserEntry".} =
  var valueType = 0'i32
  if self.iter.valid():
    while true:
      var ikey = LeveldbParsedInternalKey(userKey: LeveldbSlice())
      if self.parseKey(addr ikey) and ikey.sequence <= self.sequence:
        if valueType != 0 and cast[int32](self.userComparator.compare(ikey.userKey, ldbSlice(self.savedKey))) < 0:

          break
        valueType = int32(ikey.kind)
        if valueType == 0:
          self.savedKey.setLen(0)
          self.clearSavedValue()
        else:
          let rawValue = self.iter.value()
          let k = ldbExtractUserKey(self.iter.key())
          self.savedKey.assign(k.data, k.size)
          self.savedValue.assign(rawValue.data, rawValue.size)
      self.iter.prev()
      if not self.iter.valid():
        break
  if valueType == 0:

    self.validField = false
    self.savedKey.setLen(0)
    self.clearSavedValue()
    self.direction = kForward
  else:
    self.validField = true
