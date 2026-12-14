import api

proc destruct(self: RakDataOutput) {.impl: "rakdataoutput_destruct".} =
  discard

proc writeBytes(self: RakDataOutput, a0: pointer, a1: uint32) {.impl: "rakdataoutput_writeBytes".} =
  self.stream[].writeBits(cast[ptr uint8](a0), a1 shl 3, true)
