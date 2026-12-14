import api

proc newAppendableFile(self: LeveldbEnvWrapper, fname: string, res: ptr LeveldbWritableFile): LevelDbStatus {.impl: "leveldbenvwrapper_newAppendableFile".} =
  self.target.newAppendableFile(fname, res)

proc fileExists(self: LeveldbEnvWrapper, fname: string): bool {.impl: "leveldbenvwrapper_fileExists".} =
  self.target.fileExists(fname)

proc getChildren(self: LeveldbEnvWrapper, dir: string, res: ptr seq[string]): LevelDbStatus {.impl: "leveldbenvwrapper_getChildren".} =
  self.target.getChildren(dir, res)

proc createDir(self: LeveldbEnvWrapper, dirname: string): LevelDbStatus {.impl: "leveldbenvwrapper_createDir".} =
  self.target.createDir(dirname)

proc deleteDir(self: LeveldbEnvWrapper, dirname: string): LevelDbStatus {.impl: "leveldbenvwrapper_deleteDir".} =
  self.target.deleteDir(dirname)

proc getFileSize(self: LeveldbEnvWrapper, fname: string, fileSize: ptr uint64): LevelDbStatus {.impl: "leveldbenvwrapper_getFileSize".} =
  self.target.getFileSize(fname, fileSize)

proc lockFile(self: LeveldbEnvWrapper, fname: string, lock: ptr LeveldbFileLock): LevelDbStatus {.impl: "leveldbenvwrapper_lockFile".} =
  self.target.lockFile(fname, lock)

proc unlockFile(self: LeveldbEnvWrapper, lock: LeveldbFileLock): LevelDbStatus {.impl: "leveldbenvwrapper_unlockFile".} =
  self.target.unlockFile(lock)

proc schedule(self: LeveldbEnvWrapper, function: LeveldbEnvFunction, arg: pointer) {.impl: "leveldbenvwrapper_schedule".} =
  self.target.schedule(function, arg)

proc startThread(self: LeveldbEnvWrapper, function: LeveldbEnvFunction, arg: pointer) {.impl: "leveldbenvwrapper_startThread".} =
  self.target.startThread(function, arg)

proc getTestDirectory(self: LeveldbEnvWrapper, path: ptr string): LevelDbStatus {.impl: "leveldbenvwrapper_getTestDirectory".} =
  self.target.getTestDirectory(path)

proc newLogger(self: LeveldbEnvWrapper, fname: string, res: ptr LeveldbLogger): LevelDbStatus {.impl: "leveldbenvwrapper_newLogger".} =
  self.target.newLogger(fname, res)

proc nowMicros(self: LeveldbEnvWrapper): uint64 {.impl: "leveldbenvwrapper_nowMicros".} =
  self.target.nowMicros()

proc sleepForMicroseconds(self: LeveldbEnvWrapper, micros: int32) {.impl: "leveldbenvwrapper_sleepForMicroseconds".} =
  self.target.sleepForMicroseconds(micros)

proc destruct(self: LeveldbEnvWrapper) {.impl: "LeveldbEnvWrapper_destruct".} = discard

proc newSequentialFile(self: LeveldbEnvWrapper, fname: string, res: ptr LeveldbSequentialFile): LevelDbStatus {.impl: "leveldbenvwrapper_newSequentialFile".} =
  self.target.newSequentialFile(fname, res)

proc newRandomAccessFile(self: LeveldbEnvWrapper, fname: string, res: ptr LeveldbRandomAccessFile): LevelDbStatus {.impl: "leveldbenvwrapper_newRandomAccessFile".} =
  self.target.newRandomAccessFile(fname, res)

proc newWritableFile(self: LeveldbEnvWrapper, fname: string, res: ptr LeveldbWritableFile): LevelDbStatus {.impl: "leveldbenvwrapper_newWritableFile".} =
  self.target.newWritableFile(fname, res)

proc deleteFile(self: LeveldbEnvWrapper, fname: string): LevelDbStatus {.impl: "leveldbenvwrapper_deleteFile".} =
  self.target.deleteFile(fname)

proc renameFile(self: LeveldbEnvWrapper, src: string, target: string): LevelDbStatus {.impl: "leveldbenvwrapper_renameFile".} =
  self.target.renameFile(src, target)
