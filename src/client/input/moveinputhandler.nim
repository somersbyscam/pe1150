import api
import gamemath

proc computeMove(self: MoveInputHandler): (float32, float32) =
  var x = self.moveX
  var y = self.moveY
  if zfEq(x, 0'f32) and zfEq(y, 0'f32):
    y = 0'f32
    if self.upDown:
      y = 1'f32
    if self.downDown:
      y = y + -1'f32
    x = 0'f32
    if self.leftDown:
      x = 1'f32
    if self.rightDown:
      x = x + -1'f32
    if self.upLeftDown:
      x = x + 1'f32
      y = y + 1'f32
    if self.upRightDown:
      x = x + -1'f32
      y = y + 1'f32
    if zfNe(y, 0'f32) or zfNe(x, 0'f32):
      let len = sqrt(y * y + x * x)
      if not (len >= 0.0001'f32):
        x = 0'f32
        y = 0'f32
      else:
        let inv = 1'f32 / len
        x = x * inv
        y = y * inv
  (x, y)
proc construct(self: MoveInputHandler, inputHandler: InputHandler, options: Options) {.impl: "moveinputhandler_construct".} =
  let self {.cursor.} = self
  self.inputHandler = inputHandler
  self.registerButtonStateTracking("button.jump", addr self.jumpDown)
  self.registerButtonStateTracking("button.change_flight_height", addr self.changeFlightHeightDown)
  self.registerButtonStateTracking("button.sneak", addr self.sneakDown)
  self.registerButtonStateTracking("button.up", addr self.upDown)
  self.registerButtonStateTracking("button.down", addr self.downDown)
  self.registerButtonStateTracking("button.left", addr self.leftDown)
  self.registerButtonStateTracking("button.right", addr self.rightDown)
  self.registerButtonStateTracking("button.upleft", addr self.upLeftDown)
  self.registerButtonStateTracking("button.upright", addr self.upRightDown)
  self.registerButtonStateTracking("button.ascend", addr self.ascendDown)
  self.registerButtonStateTracking("button.descend", addr self.descendDown)
  self.registerButtonStateTracking("button.sprint", addr self.sprintDown)
  self.registerButtonStateTracking("button.fly_down_slow", addr self.flyDownSlow)
  self.registerButtonStateTracking("button.fly_up_slow", addr self.flyUpSlow)
  inputHandler.registerVectorHandler(proc (id: int16, x: float32, y: float32, z: float32, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    self.updateGGVector(id, x, y, z))
  inputHandler.registerButtonDownHandler("button.sneak_toggle", proc (focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    self.toggleSneak(), false)
  inputHandler.registerDirectionHandler(DirectionId(0), proc (x: float32, y: float32, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    self.updateMoveVector(x, y))

proc registerButtonStateTracking(self: MoveInputHandler, name: string, state: ptr bool) {.impl: "moveinputhandler_registerButtonStateTracking".} =
  let self {.cursor.} = self
  let tracked = state
  self.inputHandler.registerButtonDownHandler(name, proc (focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    self.updateButtonDown(tracked, true), false)
  self.inputHandler.registerButtonUpHandler(name, proc (focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    self.updateButtonDown(tracked, false), false)

proc updateGGVector(self: MoveInputHandler, id: int16, x: float32, y: float32, z: float32) {.impl: "moveinputhandler_updateGGVector".} =
  if id == 1:
    let ox = self.gazeDirection.x
    let oy = self.gazeDirection.y
    let oz = self.gazeDirection.z
    self.gazeDirection = Vec3(x: x, y: y, z: z)
    self.gazeDirectionDelta.x = (x - ox) + self.gazeDirectionDelta.x
    self.gazeDirectionDelta.y = (y - oy) + self.gazeDirectionDelta.y
    self.gazeDirectionDelta.z = (z - oz) + self.gazeDirectionDelta.z
  elif id == 0:
    let ox = self.gazePosition.x
    let oy = self.gazePosition.y
    let oz = self.gazePosition.z
    self.gazePosition = Vec3(x: x, y: y, z: z)
    self.gazePositionDelta.x = (x - ox) + self.gazePositionDelta.x
    self.gazePositionDelta.y = (y - oy) + self.gazePositionDelta.y
    self.gazePositionDelta.z = (z - oz) + self.gazePositionDelta.z

proc toggleSneak(self: MoveInputHandler) {.impl: "moveinputhandler_toggleSneak".} =
  self.sneakDown = not self.sneakDown

proc updateMoveVector(self: MoveInputHandler, x: float32, y: float32) {.impl: "moveinputhandler_updateMoveVector".} =
  self.moveX = x
  self.moveY = y

proc tick(self: MoveInputHandler, player: LocalPlayer) {.impl: "moveinputhandler_tick".} =
  self.unk3e = false
  self.unk3f = false
  self.jumping = false
  self.unk3d = self.sprintDown
  var jumpRequested = false
  if self.jumpDown or self.changeFlightHeightDown:
    if player.isInWater() or player.isInLava():
      self.jumping = true
    else:
      jumpRequested = true
      if player.abilities.isFlying():
        self.jumping = true
        jumpRequested = false
  if player.abilities.isFlying() and self.inputHandler.getCurrentInputMode() == InputMode.touch:
    self.sneakDown = false
  self.unk3c = self.sneakDown or self.descendDown
  var forwardHeld = self.upDown
  if fne(self.moveX, 0'f32) or fne(self.moveY, 0'f32):
    if self.upDown:
      forwardHeld = true
    else:
      let len = sqrt(self.moveY * self.moveY + self.moveX * self.moveX)
      var vx = 0'f32
      var vy = 0'f32
      if len >= 0.0001'f32:
        let inv = 1'f32 / len
        vx = self.moveX * inv
        vy = self.moveY * inv
      forwardHeld = 1'f32 * vy + 0'f32 * vx >= 0.5'f32
  if forwardHeld and player.isAutoJumpEnabled() and not player.abilities.isFlying() and not player.isRiding() and (player.isInWater() or player.isInLava()):
    self.setJumping(true)
  var slow = false
  if self.unk3c:
    slow = not player.abilities.isFlying()
  var (x, y) = self.computeMove()
  if slow:
    x = x * 0.3'f32
    y = y * 0.3'f32
  self.strafe = x
  self.forward = y
  var held = false
  if jumpRequested:
    if not (self.unk4c and self.inputHandler.getCurrentInputMode() == InputMode.touch and not player.isRiding()):
      self.jumping = true
    held = true
  self.unk4c = held
  self.unk42 = false
  if self.jumpDown or self.ascendDown:
    self.unk3e = true
  if self.sneakDown or self.descendDown:
    self.unk3f = true
  if player.abilities.isFlying() and (self.unk3e or self.unk3f):
    self.unk42 = true

proc updateXY(self: MoveInputHandler, a0: bool) {.impl: "moveinputhandler_updateXY".} =
  var (x, y) = self.computeMove()
  if a0:
    x = x * 0.3'f32
    y = y * 0.3'f32
  self.strafe = x
  self.forward = y

proc clearInputState(self: MoveInputHandler) {.impl: "moveinputhandler_clearInputState".} =
  self.strafe = 0
  self.forward = 0
  self.unk3f = false
  self.unk3e = false
  self.sneakDown = false
  self.descendDown = false
  self.ascendDown = false
  self.upDown = false
  self.downDown = false
  self.leftDown = false
  self.rightDown = false

proc clearMovementState(self: MoveInputHandler) {.impl: "moveinputhandler_clearMovementState".} =
  self.strafe = 0
  self.forward = 0
  self.unk3f = false
  self.unk3e = false
  self.upDown = false
  self.downDown = false
  self.leftDown = false
  self.rightDown = false

proc isMovingForward(self: MoveInputHandler): bool {.impl: "moveinputhandler_isMovingForward".} =
  not (self.forward <= 0)

proc updateButtonDown(self: MoveInputHandler, state: ptr bool, down: bool) {.impl: "moveinputhandler_updateButtonDown".} =
  state[] = down

proc setSneakDown(self: MoveInputHandler, down: bool) {.impl: "moveinputhandler_setSneakDown".} =
  self.sneakDown = down

proc destruct(self: MoveInputHandler) {.impl: "moveinputhandler_destruct".} =
  discard
