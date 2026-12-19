import api

proc destruct(self: ResourcePackChunkDataPacket) {.impl: "resourcepackchunkdatapacket_destruct".} =
  discard

proc getId(self: ResourcePackChunkDataPacket): int32 {.impl: "resourcepackchunkdatapacket_getId".} =
  84

proc getName(self: ResourcePackChunkDataPacket): string {.impl: "resourcepackchunkdatapacket_getName".} =
  "ResourcePackChunkDataPacket"

proc write(self: ResourcePackChunkDataPacket, stream: BinaryStream) {.impl: "resourcepackchunkdatapacket_write".} =
  stream.writeString(self.packId)
  stream.writeUnsignedInt(self.chunkIndex)
  stream.writeUnsignedInt64(self.progress)
  let n = uint32(self.data.len)
  stream.writeUnsignedInt(n)
  if cast[int32](n) > 0:
    for i in 0 ..< int(n):
      stream.writeByte(self.data[i])

proc read(self: ResourcePackChunkDataPacket, stream: BinaryStream) {.impl: "resourcepackchunkdatapacket_read".} =
  self.packId = stream.getString()
  self.chunkIndex = stream.getUnsignedInt()
  self.progress = stream.getUnsignedInt64()
  var n = stream.getUnsignedInt()
  # a length beyond the remaining bytes cannot be real
  if n > uint32(stream.buffer[].len) - stream.readPos: n = 0
  self.data.setLen(int(n))
  if cast[int32](n) > 0:
    for i in 0 ..< int(n):
      self.data[i] = stream.getByte()

proc handle(self: ResourcePackChunkDataPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "resourcepackchunkdatapacket_handle".} =
  callback.handle(source, self)

proc construct(self: ResourcePackChunkDataPacket, packId: string, chunkIndex: int32, progress: uint64, data: seq[uint8]) {.impl: "resourcepackchunkdatapacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.packId = packId
  self.chunkIndex = cast[uint32](chunkIndex)
  self.progress = progress
  self.data = data
