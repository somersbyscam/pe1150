import api
from std/strutils import find

proc construct(self: EncryptedProxyEnv, target: LeveldbEnv, key: string, contentId: string) {.impl: "encryptedproxyenv_construct".} =
  self.target = target
  self.proxied = target
  self.contentId = contentId
  self.key = key

proc NewSequentialFile(self: EncryptedProxyEnv, path: string, file: ptr LeveldbSequentialFile): LevelDbStatus {.impl: "encryptedproxyenv_NewSequentialFile".} =
  var plain: LeveldbSequentialFile = nil
  result = self.proxied.newSequentialFile(path, addr plain)
  if result.failed:
    return
  var header: array[0x100, char]
  var slice = LeveldbSlice()
  result = plain.read(0x100'u32, addr slice, addr header[0])
  if result.failed:

    return
  var encrypted = false
  if slice.size == 0x100:

    var magic: uint32
    copyMem(addr magic, addr header[4], 4)
    encrypted = magic == 0x9bcfb9fc'u32 and header[0] == '\0'
  if plain != nil:
    plain.destruct()
  plain = nil
  result = self.proxied.newSequentialFile(path, addr plain)
  if result.failed:
    return
  if not encrypted:
    file[] = plain
    return

  let reader = newLeveldbSequentialFileEncrypted(plain, self.contentId)
  result = reader.init(self.key)

  file[] = reader

proc NewRandomAccessFile(self: EncryptedProxyEnv, path: string, file: ptr LeveldbRandomAccessFile): LevelDbStatus {.impl: "encryptedproxyenv_NewRandomAccessFile".} =
  var data = ""
  result = Leveldb.readFileToString(self, path, addr data)
  file[] = LeveldbRandomAccessFileEncrypted(filename: path, data: data)

proc NewWritableFile(self: EncryptedProxyEnv, path: string, file: ptr LeveldbWritableFile): LevelDbStatus {.impl: "encryptedproxyenv_NewWritableFile".} =
  var plain: LeveldbWritableFile = nil
  result = self.proxied.newWritableFile(path, addr plain)
  if not result.failed:

    if path.find(".log") < 0:

      file[] = newLeveldbWritableFileEncrypted(plain, self.key, self.contentId)
    else:
      file[] = plain

proc DeleteFile(self: EncryptedProxyEnv, path: string): LevelDbStatus {.impl: "encryptedproxyenv_DeleteFile".} =
  self.proxied.deleteFile(path)

proc RenameFile(self: EncryptedProxyEnv, source: string, target: string): LevelDbStatus {.impl: "encryptedproxyenv_RenameFile".} =
  self.proxied.renameFile(source, target)

proc destruct(self: EncryptedProxyEnv) {.impl: "encryptedproxyenv_destruct".} =
  discard
