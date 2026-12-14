import api

proc construct(self: var UploadChunkInfo, index: int32, startByte: uint64, endByte: uint64) {.impl: "uploadchunkinfo_construct".} =
  self.index = index
  self.startByte = startByte
  self.endByte = endByte

proc `<`(self: UploadChunkInfo, other: UploadChunkInfo): bool {.impl: "uploadchunkinfo_operator".} =
  self.index < other.index

proc `==`(self: UploadChunkInfo, other: UploadChunkInfo): bool {.impl: "uploadchunkinfo_operatorV2".} =
  self.index == other.index

proc size(self: UploadChunkInfo): int32 {.impl: "uploadchunkinfo_size".} =
  cast[int32](uint32(self.endByte and 0xffffffff'u64) + 1'u32 - uint32(self.startByte and 0xffffffff'u64))

proc containsByte(self: UploadChunkInfo, position: int32): bool {.impl: "uploadchunkinfo_containsByte".} =
  let byteIndex = cast[uint64](int64(position))
  self.startByte <= byteIndex and byteIndex <= self.endByte

proc isValid(self: UploadChunkInfo): bool {.impl: "uploadchunkinfo_isValid".} =
  self.index >= 0 and self.startByte <= self.endByte
