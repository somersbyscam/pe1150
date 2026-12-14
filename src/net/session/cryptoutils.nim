import api

proc hashFileContent(hash: CryptoHashHash, path: string) =
  let file = stdioFopen(path, "rb")
  if file == nil:
    return
  discard stdioFseek(file, 0, 2)
  discard stdioFseek(file, 0, 0)
  var buffer: array[0x400, uint8]
  while true:
    let count = stdioFread(addr buffer[0], 1'u32, 0x400'u32, file)
    if count == 0:
      break
    hash.update(addr buffer[0], count)
  discard stdioFclose(file)

proc getFileChecksum(T: typedesc[CryptoUtils], path: string): string {.impl: "cryptoutils_getFileChecksum".} =
  let hash = newCryptoHashHash(CryptoHashHashType(2))
  hashFileContent(hash, path)
  hash.final()

proc getDirectroyChecksum(T: typedesc[CryptoUtils], path: string): string {.impl: "cryptoutils_getDirectroyChecksum".} =
  let hash = newCryptoHashHash(CryptoHashHashType(2))
  discard McFile.forEachIn(path, true, proc (entry: string, info: pointer) {.closure, raises: [].} =
    let name = Util.getFileNameWithExt(entry)
    hash.update(cast[pointer](cstring(name)), uint32(name.len))
    if not McFile.isDirectory(cast[ptr McFileStat](info)[]):
      hashFileContent(hash, entry))
  hash.final()
