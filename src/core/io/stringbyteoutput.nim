import api

proc destruct(self: StringByteOutput) {.impl: "stringbyteoutput_destruct".} =
  discard

proc writeBytes(self: StringByteOutput, src: pointer, n: uint32) {.impl: "stringbyteoutput_writeBytes".} =
  if n > 0:
    let old = self.buffer[].len
    self.buffer[].setLen(old + int(n))
    copyMem(addr self.buffer[][old], src, int(n))
