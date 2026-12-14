import api

proc trimMemoryPool(T: typedesc[SubChunk]): bool {.impl: "subchunk_trimMemoryPool".} =
  if SubChunk.mPool.isNil:
    SubChunk.mPool = newPoolAllocator(0x2808)
  SubChunk.mPool.trim()

proc fillLight(self: var SubChunk, maxSkyLight: bool, fullyLit: bool) =
  let fill = if fullyLit: 0xff'u8 elif maxSkyLight: 0xf0'u8 else: 0'u8
  for i in 0 ..< 4096:
    self.light[i] = fill

proc construct(self: var SubChunk, maxSkyLight: bool, fullyLit: bool) {.impl: "subchunk_construct".} =
  construct(self.dirtyTicksCounter)
  zeroMem(addr self.blocks, 4096)
  zeroMem(addr self.data, 2048)
  self.fillLight(maxSkyLight, fullyLit)

proc reset(self: var SubChunk, maxSkyLight: bool, fullyLit: bool) {.impl: "subchunk_reset".} =
  zeroMem(addr self.blocks, 4096)
  zeroMem(addr self.data, 2048)
  self.fillLight(maxSkyLight, fullyLit)

proc deserialize(self: var SubChunk, input: IDataInput) {.impl: "subchunk_deserialize".} =
  discard input.readByte()
  discard input.readBytes(addr self.blocks, 0x1000)
  discard input.readBytes(addr self.data, 0x800)

proc deserializeLighting(self: var SubChunk, input: IDataInput) {.impl: "subchunk_deserializeLighting".} =
  for i in 0 ..< 0x800:
    let v = cast[uint8](input.readByte())
    self.light[i * 2] = (self.light[i * 2] and 0x0f) or (v shl 4)
    self.light[i * 2 + 1] = (self.light[i * 2 + 1] and 0x0f) or (v and 0xf0)
  for i in 0 ..< 0x800:
    let v = cast[uint8](input.readByte())
    self.light[i * 2] = (self.light[i * 2] and 0xf0) or (v and 0x0f)
    self.light[i * 2 + 1] = (self.light[i * 2 + 1] and 0xf0) or (v shr 4)

proc serialize(self: var SubChunk, output: IDataOutput) {.impl: "subchunk_serialize".} =
  output.writeByte(0'i8)
  output.writeBytes(addr self.blocks, 0x1000)
  output.writeBytes(addr self.data, 0x800)

proc legacySerializeLighting(self: var SubChunk, output: IDataOutput) {.impl: "subchunk_legacySerializeLighting".} =
  for i in 0 ..< 0x800:
    output.writeByte(cast[int8]((self.light[i * 2 + 1] and 0xf0) or (self.light[i * 2] shr 4)))
  for i in 0 ..< 0x800:
    output.writeByte(cast[int8]((self.light[i * 2 + 1] shl 4) or (self.light[i * 2] and 0x0f)))

proc hasBlocks(self: SubChunk): bool {.impl: "subchunk_hasBlocks".} =
  for b in self.blocks:
    if b != 0:
      return true
  false

proc isAllMask(self: SubChunk, light: array[4096, uint8], mask: uint8): bool {.impl: "subchunk_isAllMask".} =
  for b in light:
    if b != mask:
      return false
  true

proc scanIsEmpty(self: SubChunk, checkLightZero: bool): bool {.impl: "subchunk_scanIsEmpty".} =
  if checkLightZero:
    for b in self.light:
      if b != 0:
        return false
  else:
    let mask = (Brightness.MAX.value shl 4) or (Brightness.MIN.value and 0x0f)
    for b in self.light:
      if b != mask:
        return false
  for b in self.blocks:
    if b != 0:
      return false
  for b in self.data:
    if b != 0:
      return false
  true
