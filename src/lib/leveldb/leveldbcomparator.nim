import api

proc bytewiseComparator(T: typedesc[Leveldb]): LeveldbComparator {.impl: "leveldbcomparator_bytewiseComparator".} =
  LeveldbPort.initOnce(addr Leveldb.bytewiseOnce, proc () {.nimcall, raises: [].} = Leveldb.initModule())
  Leveldb.bytewise

proc initModule(T: typedesc[Leveldb]) {.impl: "leveldbcomparator_initModule".} =
  Leveldb.bytewise = LeveldbBytewiseComparatorImpl()

proc destruct(self: LeveldbComparator) {.impl: "leveldbcomparator_destruct".} =
  discard
