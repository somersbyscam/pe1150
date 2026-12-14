import api
import statushelpers

proc destruct(self: LeveldbMemTableInserter) {.impl: "leveldbmemtableinserter_destruct".} = discard

proc put(self: LeveldbMemTableInserter, key: LeveldbSlice, value: LeveldbSlice) {.impl: "leveldbmemtableinserter_put".} =
  self.mem[].add(self.sequence, ldbTypeValue, key, value)
  self.sequence += 1

proc delete(self: LeveldbMemTableInserter, key: LeveldbSlice) {.impl: "leveldbmemtableinserter_delete".} =
  self.mem[].add(self.sequence, ldbTypeDeletion, key, LeveldbSlice())
  self.sequence += 1
