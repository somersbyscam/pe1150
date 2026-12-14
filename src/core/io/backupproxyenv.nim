import api

proc construct(self: BackupProxyEnv, target: LeveldbEnv) {.impl: "backupproxyenv_construct".} =
  self.target = target
  self.proxied = target
  discard threadAtomicXchg8(addr self.unk0c, 0)
  discard threadAtomicXchg8(addr self.paused, 0)
  discard threadAtomicXchg8(addr self.unk0e, 0)

proc NewSequentialFile(self: BackupProxyEnv, path: string, file: ptr LeveldbSequentialFile): LevelDbStatus {.impl: "backupproxyenv_NewSequentialFile".} =
  threadSpinLock(addr self.unk0c)
  result = self.proxied.newSequentialFile(path, file)
  threadSpinUnlock(addr self.unk0c)

proc NewRandomAccessFile(self: BackupProxyEnv, path: string, file: ptr LeveldbRandomAccessFile): LevelDbStatus {.impl: "backupproxyenv_NewRandomAccessFile".} =
  threadSpinLock(addr self.unk0c)
  result = self.proxied.newRandomAccessFile(path, file)
  threadSpinUnlock(addr self.unk0c)

proc NewWritableFile(self: BackupProxyEnv, path: string, file: ptr LeveldbWritableFile): LevelDbStatus {.impl: "backupproxyenv_NewWritableFile".} =
  threadSpinLock(addr self.unk0c)
  result = self.proxied.newWritableFile(path, file)
  threadSpinUnlock(addr self.unk0c)

proc DeleteFile(self: BackupProxyEnv, path: string): LevelDbStatus {.impl: "backupproxyenv_DeleteFile".} =
  let wasPaused = threadAtomicXchg8(addr self.paused, 1) != 0
  if wasPaused:
    return ldbMakeStatus(ldbStatusIOError, "", "")
  result = self.proxied.deleteFile(path)
  self.paused = false

proc RenameFile(self: BackupProxyEnv, source: string, target: string): LevelDbStatus {.impl: "backupproxyenv_RenameFile".} =
  let wasPaused = threadAtomicXchg8(addr self.paused, 1) != 0
  if wasPaused:
    return ldbMakeStatus(ldbStatusIOError, "", "")
  result = self.proxied.renameFile(source, target)
  self.paused = false

proc pauseModificationsAndGetFiles(self: BackupProxyEnv, directory: string): seq[string] {.impl: "backupproxyenv_pauseModificationsAndGetFiles".} =
  threadSpinLock(addr self.unk0e)
  if threadAtomicXchg8(addr self.paused, 1) != 0:
    threadSpinUnlock(addr self.unk0e)
    return
  threadSpinLock(addr self.unk0c)
  var children: seq[string]

  discard self.getChildren(directory, addr children)
  for name in children:
    if name != "." and name != ".." and name != "LOCK":
      result.add name
  threadSpinUnlock(addr self.unk0c)
  threadSpinUnlock(addr self.unk0e)

proc resumeModifications(self: BackupProxyEnv) {.impl: "backupproxyenv_resumeModifications".} =
  threadSpinLock(addr self.unk0e)
  self.paused = false
  threadSpinUnlock(addr self.unk0e)

proc destruct(self: BackupProxyEnv) {.impl: "backupproxyenv_destruct".} =
  discard
