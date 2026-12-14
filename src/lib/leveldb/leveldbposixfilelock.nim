import api

proc destruct(self: LeveldbPosixFileLock) {.impl: "leveldbposixfilelock_destruct".} =
  LeveldbFileLock_destruct(self)
