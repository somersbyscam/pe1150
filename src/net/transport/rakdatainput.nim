import api

proc destruct(self: RakDataInput) {.impl: "rakdatainput_destruct".} =
  discard

proc readBytes(self: RakDataInput, dst: pointer, n: uint32): bool {.impl: "rakdatainput_readBytes".} =
  let left = uint32(self.numBytesLeft())
  if n <= left:
    discard self.stream[].readBits(cast[ptr uint8](dst), n shl 3, true)
  n <= left

proc numBytesLeft(self: RakDataInput): int32 {.impl: "rakdatainput_numBytesLeft".} =
  let bits = self.stream
  int32((bits.numberOfBitsUsed - bits.readOffset) shr 3)
