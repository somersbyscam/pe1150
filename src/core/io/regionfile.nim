import api

proc construct(self: RegionFile, directory: string) {.impl: "regionfile_construct".} =
  self.file = nil
  self.path = directory & "/" & "chunks.dat"
  self.sectorFree = SortedMap[int32, bool]()

proc destruct(self: RegionFile) {.impl: "regionfile_destruct".} =
  if self.file != nil:
    discard stdioFclose(cast[ptr SFILE](self.file))
    self.file = nil
  self.sectorFree.clear()

proc close(self: RegionFile) {.impl: "regionfile_close".} =
  if self.file != nil:
    discard stdioFclose(cast[ptr SFILE](self.file))
    self.file = nil

proc open(self: RegionFile): bool {.impl: "regionfile_open".} =
  if self.file != nil:
    discard stdioFclose(cast[ptr SFILE](self.file))
    self.file = nil
  for i in 0 ..< 1024:
    self.offsets[i] = 0
  self.file = stdioFopen(self.path, "r+b")
  if self.file == nil:
    self.file = stdioFopen(self.path, "w+b")
    if self.file == nil:
      return false
    discard stdioFwrite(addr self.offsets[0], 4, 0x400, cast[ptr SFILE](self.file))
    self.sectorFree.mgetOrPut(0, false) = false
  else:
    discard stdioFread(addr self.offsets[0], 4, 0x400, cast[ptr SFILE](self.file))
    self.sectorFree.mgetOrPut(0, false) = false
    for i in 0 ..< 1024:
      let entry = cast[uint32](self.offsets[i])
      if entry != 0 and (entry and 0xff) != 0:
        var sector = cast[int32](entry) shr 8
        var count = entry and 0xff
        while count != 0:
          self.sectorFree.mgetOrPut(sector, false) = false
          sector = sector + 1
          count = count - 1
  self.file != nil

proc readChunk(self: RegionFile, x: int32, z: int32, dest: ptr ptr RakBitStream): bool {.impl: "regionfile_readChunk".} =
  let entry = cast[uint32](self.offsets[z * 0x20 + x])
  if entry == 0:
    return false
  let file = cast[ptr SFILE](self.file)
  discard stdioFseek(file, cast[int32]((entry and 0xfffff00'u32) shl 4), 0)
  var length = 0'u32
  discard stdioFread(addr length, 4, 1, file)
  let size = cast[int32](length - 4)
  if size < 1:
    dest[] = nil
    return false

  let buffer = alloc(int(size))
  discard stdioFread(buffer, 1, uint32(size), file)

  let stream = cast[ptr RakBitStream](alloc0(sizeof(RakBitStream)))
  construct(stream[], cast[ptr uint8](buffer), uint32(size), false)
  dest[] = stream
  true

proc writeChunk(self: RegionFile, x: int32, z: int32, data: var RakBitStream): bool {.impl: "regionfile_writeChunk".} =
  let bits = cast[int32](data.numberOfBitsUsed)
  let bytes = ((cast[uint32](bits) + 7'u32) shr 3) + 4
  if bytes >= 0x100000'u32:
    return false
  let file = cast[ptr SFILE](self.file)
  let index = z * 0x20 + x
  let entry = cast[uint32](self.offsets[index])
  let sector = cast[int32](entry) shr 8
  let spare = bytes shr 12
  let needed = spare + 1
  if sector == 0 or (entry and 0xff) != needed:
    if (entry and 0xff) != 0:
      var count = entry and 0xff
      var freed = sector
      while count != 0:
        self.sectorFree.mgetOrPut(freed, false) = true
        freed = freed + 1
        count = count - 1
    var start = 0'i32
    var run = 0'i32
    block search:
      while true:
        let candidate = run + start
        if candidate notin self.sectorFree:
          discard stdioFseek(file, 0, 2)
          let missing = cast[int32](needed) - run
          if missing > 0:
            for k in 0 ..< missing:
              discard stdioFwrite(addr self.unk100c[0], 4, 0x400, file)
              self.sectorFree.mgetOrPut(start + k, false) = true
          break search
        if not self.sectorFree.mgetOrPut(candidate, false):
          start = candidate + 1
          run = 0
          continue
        let more = run < cast[int32](spare)
        run = run + 1
        if not more:
          break search
    self.offsets[index] = cast[int32]((cast[uint32](start) shl 8) or needed)
    var taken = start
    var count = needed
    while count != 0:
      self.sectorFree.mgetOrPut(taken, false) = false
      taken = taken + 1
      count = count - 1
    discard stdioFseek(file, start shl 12, 0)
    var length = bytes
    discard stdioFwrite(addr length, 4, 1, file)
    discard stdioFwrite(data.data, 1, (cast[uint32](bits) + 7'u32) shr 3, file)
    discard stdioFseek(file, index * 4, 0)
    discard stdioFwrite(addr self.offsets[index], 4, 1, file)
  else:
    discard stdioFseek(file, sector shl 12, 0)
    var length = bytes
    discard stdioFwrite(addr length, 4, 1, file)
    discard stdioFwrite(data.data, 1, (cast[uint32](bits) + 7'u32) shr 3, file)
  true

proc write(self: RegionFile, sector: int32, data: var RakBitStream): bool {.impl: "regionfile_write".} =
  let file = cast[ptr SFILE](self.file)
  discard stdioFseek(file, sector shl 12, 0)
  let bits = cast[int32](data.numberOfBitsUsed)
  var length = ((cast[uint32](bits) + 7'u32) shr 3) + 4
  discard stdioFwrite(addr length, 4, 1, file)
  discard stdioFwrite(data.data, 1, (cast[uint32](bits) + 7'u32) shr 3, file)
  true
