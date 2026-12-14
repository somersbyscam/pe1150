import api

proc degreesToByte(T: typedesc[PacketUtil], degrees: float32): int8 {.impl: "packetutil_degreesToByte".} =
  cast[int8](ftoi(degrees * 0.7111111283302307'f32))

proc byteToDegrees(T: typedesc[PacketUtil], value: int8): float32 {.impl: "packetutil_byteToDegrees".} =
  float32(value) * 1.40625'f32
