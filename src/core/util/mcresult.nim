import api

proc construct(self: var MCRESULT, success: bool, category: MCCATEGORY, code: uint16) {.impl: "mcresult_construct".} =
  self.success = success
  self.category = uint8(int32(category) and 0xff)
  self.code = code

proc construct(self: var MCRESULT, fullCode: int32) {.impl: "mcresult_constructV2".} =
  self.success = fullCode > -1
  self.category = uint8((cast[uint32](fullCode) shr 16) and 0xff)
  self.code = uint16(cast[uint32](fullCode) and 0xffff)

proc `==`(self: MCRESULT, other: MCRESULT): bool {.impl: "mcresult_operator".} =
  self.success == other.success and self.category == other.category and self.code == other.code

proc `!=`(self: MCRESULT, other: MCRESULT): bool {.impl: "mcresult_operatorV2".} =
  not (self.success == other.success and self.category == other.category and self.code == other.code)

proc isSuccess(self: MCRESULT): bool {.impl: "mcresult_isSuccess".} =
  self.success

proc isSuccess(T: typedesc[MCRESULT], fullCode: int32): bool {.impl: "mcresult_isSuccessV2".} =
  fullCode > -1

proc getFullCode(self: MCRESULT): int32 {.impl: "mcresult_getFullCode".} =
  cast[int32]((uint32(self.code) or (uint32(self.category) shl 16) or (uint32(self.success) shl 31)) xor 0x80000000'u32)
