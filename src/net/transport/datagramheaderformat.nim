import api

proc readBit(stream: ptr RakBitStream, field: var bool) =
  let next = stream.readOffset + 1'u32
  if stream.numberOfBitsUsed >= next:
    field = (stream.data[stream.readOffset shr 3] and (0x80'u8 shr uint8(stream.readOffset and 7'u32))) != 0
    stream.readOffset = next

proc align(offset: uint32): uint32 =
  offset + ((not (offset + 7'u32)) and 7'u32)

proc writeBit(stream: ptr RakBitStream, bit: bool) =
  if bit:
    stream[].write1()
  else:
    stream[].write0()

proc Deserialize(self: var DatagramHeaderFormat, stream: ptr RakBitStream) {.impl: "datagramheaderformat_Deserialize".} =
  let bits = stream
  readBit(bits, self.isValid)
  readBit(bits, self.isACK)
  if not self.isACK:
    readBit(bits, self.isNAK)
    if not self.isNAK:
      readBit(bits, self.isPacketPair)
      readBit(bits, self.isContinuousSend)
      readBit(bits, self.needsBAndAs)
      let aligned = align(bits.readOffset)
      bits.readOffset = aligned
      if aligned + 0x18'u32 <= bits.numberOfBitsUsed:
        let networkOrder = RakBitStream.isNetworkOrderInternal()
        let at = bits.readOffset shr 3
        let b0 = uint32(bits.data[at])
        let b1 = uint32(bits.data[at + 1])
        let b2 = uint32(bits.data[at + 2])
        if not networkOrder:
          self.datagramNumber = b0 or (b1 shl 8) or (b2 shl 16)
        else:
          self.datagramNumber = (b0 shl 24) or (b1 shl 16) or (b2 shl 8)
        bits.readOffset = bits.readOffset + 0x18'u32
    else:
      self.isPacketPair = false
  else:
    self.isNAK = false
    self.isPacketPair = false
    readBit(bits, self.hasBAndAS)
    bits.readOffset = align(bits.readOffset)
    if self.hasBAndAS:
      if not RakBitStream.isNetworkOrderInternal():
        var wire: array[4, uint8]
        if stream[].readBits(addr wire[0], 0x20, true):
          RakBitStream.reverseBytes(addr wire[0], cast[ptr uint8](addr self.arrivalRate), 4)
      else:
        discard stream[].readBits(cast[ptr uint8](addr self.arrivalRate), 0x20, true)

proc Serialize(self: var DatagramHeaderFormat, stream: ptr RakBitStream) {.impl: "datagramheaderformat_Serialize".} =
  let bits = stream
  stream[].write1()
  if not self.isACK:
    stream[].write0()
    if not self.isNAK:
      stream[].write0()
      writeBit(stream, self.isPacketPair)
      writeBit(stream, self.isContinuousSend)
      writeBit(stream, self.needsBAndAs)
      bits.numberOfBitsUsed = align(bits.numberOfBitsUsed)
      stream[].addBitsAndReallocate(0x18)
      let networkOrder = RakBitStream.isNetworkOrderInternal()
      let at = bits.numberOfBitsUsed shr 3
      let b0 = uint8(self.datagramNumber and 0xff'u32)
      let b1 = uint8((self.datagramNumber shr 8) and 0xff'u32)
      let b2 = uint8((self.datagramNumber shr 16) and 0xff'u32)
      let b3 = uint8(self.datagramNumber shr 24)
      if not networkOrder:
        bits.data[at] = b0
        bits.data[at + 1] = b1
        bits.data[at + 2] = b2
      else:
        bits.data[at] = b3
        bits.data[at + 1] = b2
        bits.data[at + 2] = b1
      bits.numberOfBitsUsed = bits.numberOfBitsUsed + 0x18'u32
    else:
      stream[].write1()
  else:
    stream[].write1()
    writeBit(stream, self.hasBAndAS)
    bits.numberOfBitsUsed = align(bits.numberOfBitsUsed)
    if self.hasBAndAS:
      if not RakBitStream.isNetworkOrderInternal():
        var wire: array[4, uint8]
        RakBitStream.reverseBytes(cast[ptr uint8](addr self.arrivalRate), addr wire[0], 4)
        stream[].writeBits(addr wire[0], 0x20, true)
      else:
        stream[].writeBits(cast[ptr uint8](addr self.arrivalRate), 0x20, true)
