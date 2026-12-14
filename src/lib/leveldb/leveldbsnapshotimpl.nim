import api

proc destruct(self: LeveldbSnapshotImpl) {.impl: "leveldbsnapshotimpl_destruct".} =
  LeveldbSnapshot_destruct(self)
