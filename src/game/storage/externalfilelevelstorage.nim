import api

proc writeLevelDat(T: typedesc[ExternalFileLevelStorage], path: string, data: LevelData): bool {.impl: "externalfilelevelstorage_writeLevelDat".} =
  discard data.getSeed()
  let file = stdioFopen(path, "wb")
  if file == nil:
    return false
  var stream: RakBitStream
  construct(stream)
  let tag = data.createTag()
  if tag != nil:
    Tag.writeNamedTag(tag.getName(), tag, RakDataOutput(stream: addr stream))
  var version = int32(data.getStorageVersion())
  discard stdioFwrite(addr version, 4'u32, 1'u32, file)
  var length = (stream.numberOfBitsUsed + 7) shr 3
  discard stdioFwrite(addr length, 4'u32, 1'u32, file)
  discard stdioFwrite(stream.data, 1'u32, length, file)
  discard stdioFclose(file)
  destruct(stream)
  true

proc saveLevelData(T: typedesc[ExternalFileLevelStorage], path: string, data: LevelData) {.impl: "externalfilelevelstorage_saveLevelData".} =
  let directory = path & "/"
  let fresh = directory & "level.dat_new"
  let current = directory & "level.dat"
  let old = directory & "level.dat_old"
  if not ExternalFileLevelStorage.writeLevelDat(fresh, data):
    return
  discard stdioRemove(old)
  if McFile.exists(current):
    if not McFile.rename(current, old):
      return
    discard stdioRemove(current)
  if McFile.rename(fresh, current):
    discard stdioRemove(fresh)
    let nameFile = directory & "/levelname.txt"
    if not McFile.exists(nameFile):
      ExternalFileLevelStorage.makeReadableLevelnameFile(nameFile, data.getLevelName())

proc makeReadableLevelnameFile(T: typedesc[ExternalFileLevelStorage], path: string, name: string) {.impl: "externalfilelevelstorage_makeReadableLevelnameFile".} =
  discard fstreamWriteText(path, name)

proc leU32(data: string, at: int): uint32 =
  uint32(uint8(data[at])) or (uint32(uint8(data[at + 1])) shl 8) or
    (uint32(uint8(data[at + 2])) shl 16) or (uint32(uint8(data[at + 3])) shl 24)

proc readLevelDataFromData(T: typedesc[ExternalFileLevelStorage], data: string, levelData: LevelData): bool {.impl: "externalfilelevelstorage_readLevelDataFromData".} =
  if data.len < 8:
    return false
  let version = cast[int32](leU32(data, 0))
  let length = leU32(data, 4)
  var buffer = newString(int(length))
  let available = min(int(length), data.len - 8)
  if available > 0:
    copyMem(addr buffer[0], unsafeAddr data[8], available)
  var stream: RakBitStream
  construct(stream, if length != 0: cast[ptr uint8](addr buffer[0]) else: nil, length, false)
  result = true
  if version == 1:
    levelData.v1_read(stream, StorageVersion(1))
  elif version > 1:
    let tag = NbtIo.read(RakDataInput(stream: addr stream))
    result = tag != nil
    if result:
      levelData.getTagData(tag)
  destruct(stream)

proc readLevelDataFromFile(T: typedesc[ExternalFileLevelStorage], path: string, levelData: LevelData): bool {.impl: "externalfilelevelstorage_readLevelDataFromFile".} =
  var filename = path & "/level.dat"
  var file = stdioFopen(filename, "rb")
  if file == nil:
    filename = path & "/level.dat_old"
    file = stdioFopen(filename, "rb")
    if file == nil:
      return false
  discard stdioFseek(file, 0, 2)
  let size = uint32(stdioFtell(file))
  stdioRewind(file)
  if size != 0:
    var content = newString(int(size))
    let count = stdioFread(addr content[0], 1'u32, size, file)
    if count == size:
      discard ExternalFileLevelStorage.readLevelDataFromData(content, levelData)
  discard stdioFclose(file)
  true

proc getImportantFiles(T: typedesc[ExternalFileLevelStorage]): seq[string] {.impl: "externalfilelevelstorage_getImportantFiles".} =
  @["level.dat_old", "level.dat_new", "level.dat", "levelname.txt"]
