import api

proc destruct(self: LeveldbEmptyIterator) {.impl: "leveldbemptyiterator_destruct".} =
  LeveldbIterator_destruct(self)

proc valid(self: LeveldbEmptyIterator): bool {.impl: "leveldbemptyiterator_valid".} =
  false

proc seekToFirst(self: LeveldbEmptyIterator) {.impl: "leveldbemptyiterator_seekToFirst".} =
  discard

proc seekToLast(self: LeveldbEmptyIterator) {.impl: "leveldbemptyiterator_seekToLast".} =
  discard

proc seek(self: LeveldbEmptyIterator, a0: LeveldbSlice) {.impl: "leveldbemptyiterator_seek".} =
  discard

proc next(self: LeveldbEmptyIterator) {.impl: "leveldbemptyiterator_next".} =
  discard

proc prev(self: LeveldbEmptyIterator) {.impl: "leveldbemptyiterator_prev".} =
  discard

proc key(self: LeveldbEmptyIterator): LeveldbSlice {.impl: "leveldbemptyiterator_key".} =
  LeveldbSlice()

proc value(self: LeveldbEmptyIterator): LeveldbSlice {.impl: "leveldbemptyiterator_value".} =
  LeveldbSlice()

proc status(self: LeveldbEmptyIterator): LevelDbStatus {.impl: "leveldbemptyiterator_status".} =
  self.statusVal
