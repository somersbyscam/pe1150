import api

proc construct(self: var ZipFile, fileInterface: FileInterface, path: string, mutex: pointer) {.impl: "zipfile_construct".} =
  self.wrapper.construct(fileInterface)
  self.mutex = mutex
  threadMutexLock(mutex)
  self.handle = unzOpen64(path, self.wrapper.getZipFunctions())

proc destruct(self: var ZipFile) {.impl: "zipfile_destruct".} =
  discard unzCloseCurrentFile(self.handle)
  discard unzClose(self.handle)
  threadMutexUnlock(self.mutex)
  zlibFileFuncsFree(self.wrapper.zipFunctions)
  self.wrapper.zipFunctions = nil
