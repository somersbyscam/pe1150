import api

proc construct(self: var LeveldbOptions) {.impl: "leveldboptions_construct".} =
  self.comparator = Leveldb.bytewiseComparator()
  self.createIfMissing = false
  self.errorIfExists = false
  self.paranoidChecks = false
  self.env = LeveldbEnv.default()
  self.infoLog = nil
  self.writeBufferSize = 4 shl 20
  self.maxOpenFiles = 1000
  self.blockCache = nil
  self.blockSize = 4096
  self.blockRestartInterval = 16
  self.filterPolicy = nil
  for i in 0 ..< 256:
    self.compressors[i] = default(Unowned[LeveldbCompressor])
  self.reuseLogs = false
