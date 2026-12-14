import api

proc construct(self: var RakWebSocketDataFrameParser, a0: bool) {.impl: "rakwebsocketdataframeparser_construct".} =
  self.pending = nil
  self.frame = nil
  self.onFail = nil
  self.masked = a0

proc destruct(self: var RakWebSocketDataFrameParser) {.impl: "rakwebsocketdataframeparser_destruct".} =
  discard

proc readFrame(self: var RakWebSocketDataFrameParser, stream: var RakBitStream): RakWebSocketDataFrame {.impl: "rakwebsocketdataframeparser_readFrame".} =
  if self.frame == nil:
    self.frame = newRakWebSocketDataFrame()
  while stream.numberOfBitsUsed != stream.readOffset:
    let frame = self.frame
    case frame.parseState
    of 0:
      if uint32(stream.numberOfBitsUsed + 7 - stream.readOffset) < 0x10:
        return frame
      discard stream.readAlignedBytes(cast[ptr uint8](addr frame.header), 2)
      if frame.header.getRSV1Bit() != 0 or frame.header.getRSV2Bit() != 0 or frame.header.getRSV3Bit() != 0:
        return self.failReadFrame("Frame Error: Reserved bits set but extensions aren't supported.", CloseStatusCode(0x3f0))
      if RakWebSocketDataFrame.isUnsupported(frame.header.getOpCode()):
        return self.failReadFrame("Frame Error: Reserved non-control or control opcodes used...but not supported in RFC 6455 spec.", CloseStatusCode(0x3f0))
      if not self.masked:
        if frame.header.getMaskBit() == 0:
          return self.failReadFrame("Frame Error: Client frame was NOT MASKED, violates RFC 6455 spec.", CloseStatusCode(0x3ea))
      elif frame.header.getMaskBit() != 0:
        return self.failReadFrame("Frame Error: Server frame was MASKED, violates RFC 6455 spec.", CloseStatusCode(0x3ea))
      if frame.header.getOpCode() == 8 and frame.header.getPayloadLength() != 0 and frame.header.getPayloadLength() < 2:
        return self.failReadFrame("Frame Error: Close frames with Application data MUST have 2 bytes reserved for status code.", CloseStatusCode(0x3ea))
      if not RakWebSocketDataFrame.isControl(frame.header.getOpCode()):
        if RakWebSocketDataFrame.isNonControl(frame.header.getOpCode()):
          if self.pending != nil and self.pending.parseState != 5:
            return self.failReadFrame("Frame Error: Server sent new non-control message before finishing previous non-control fragmented message.", CloseStatusCode(0x3ea))
          if frame.header.getFinBit() == 0:
            self.pending = newRakWebSocketDataFrame()
            self.pending.header.b0 = frame.header.b0
            self.pending.header.b1 = frame.header.b1
      else:
        if frame.header.getFinBit() == 0:
          return self.failReadFrame("Frame Error: Server sent fragmented control frame, violates RFC 6455 spec.", CloseStatusCode(0x3ea))
        if frame.header.getPayloadLength() > 0x7d:
          return self.failReadFrame("Frame Error: Server sent control frame with a payload length > 125.", CloseStatusCode(0x3ea))
      frame.remaining = 0
      if frame.header.getPayloadLength() == 0x7f:
        frame.parseState = 1
        frame.lengthBytes = 8
      elif frame.header.getPayloadLength() == 0x7e:
        frame.parseState = 1
        frame.lengthBytes = 2
      else:
        frame.remaining = uint64(frame.header.getPayloadLength())
        frame.parseState = 2
    of 1:
      var b = 0'u8
      discard stream.readAlignedBytes(addr b, 1)
      frame.remaining = (frame.remaining shl 8) or uint64(b)
      frame.lengthBytes -= 1
      if frame.lengthBytes == 0:
        if (frame.remaining shr 32) != 0:
          return self.failReadFrame("Frame Error: Data Frames with payloads greater than max int aren't supported.", CloseStatusCode(0x3f1))
        frame.parseState = 2
    of 2:
      var proceed = true
      if not self.masked:
        var b = 0'u8
        discard stream.readAlignedBytes(addr b, 1)
        frame.mask = uint32(b) or (frame.mask shl 8)
        if not self.masked:
          frame.maskBytes -= 1
          if frame.maskBytes != 0:
            proceed = false
      if proceed:
        if frame.header.getOpCode() == 8 and frame.remaining != 0:
          frame.parseState = 3
        else:
          frame.parseState = 4
    of 3:
      var b = 0'u8
      discard stream.readAlignedBytes(addr b, 1)
      frame.closeCode = uint16(((uint32(frame.closeCode) shl 8) or uint32(b)) and 0xffff'u32)
      frame.codeBytes -= 1
      if frame.codeBytes == 0:
        frame.parseState = 4
    of 4:
      var whole = true
      var target = frame
      if not RakWebSocketDataFrame.isContinuation(frame.header.getOpCode()):
        if RakWebSocketDataFrame.isNonControl(frame.header.getOpCode()) and frame.header.getFinBit() == 0:
          whole = false
          target = self.pending
      else:
        whole = false
        target = self.pending
      var count = (stream.numberOfBitsUsed + 7 - stream.readOffset) shr 3
      if uint32(frame.remaining and 0xffffffff'u64) <= count:
        count = uint32(frame.remaining and 0xffffffff'u64)
      let before = target.payload.numberOfBitsUsed
      target.payload.write(stream, count * 8)
      frame.remaining -= uint64(count)
      if not self.masked:
        RakWebSocketDataFrame.maskUnmaskData(cast[ptr uint8](cast[uint](target.payload.data) + uint((before + 7) shr 3)), count, frame.mask)
      if frame.remaining == 0:
        if not (whole or frame.header.getFinBit() == 0):
          let done = self.pending
          done.parseState = 5
          self.pending = nil
          return done
        frame.parseState = 5
        self.frame = nil
        return frame
    else:
      discard
  self.frame

proc failReadFrame(self: var RakWebSocketDataFrameParser, reason: string, code: CloseStatusCode): RakWebSocketDataFrame {.impl: "rakwebsocketdataframeparser_failReadFrame".} =
  self.frame.parseState = 6
  if self.onFail != nil:
    self.onFail(reason, code)
  result = self.frame
  self.frame = nil

proc setOnFailHandler(self: var RakWebSocketDataFrameParser, handler: proc (a0: string, a1: CloseStatusCode) {.closure, raises: [].}) {.impl: "rakwebsocketdataframeparser_setOnFailHandler".} =
  self.onFail = handler
