import api

proc render(self: MoveInput, a: float32) {.impl: "moveinput_render".} =
  discard

proc setKey(self: MoveInput, key: int32, down: bool) {.impl: "moveinput_setKey".} =
  discard

proc allowPicking(self: MoveInput, x: float32, y: float32): bool {.impl: "moveinput_allowPicking".} =
  true

proc setJumping(self: MoveInput, jumping: bool) {.impl: "moveinput_setJumping".} =
  self.jumping = jumping

proc destruct(self: MoveInput) {.impl: "moveinput_destruct".} =
  discard
