import gamemath
import api
import gfx/entity/gfxentitytypes
import gfx/models/gfxmodelstypes

func hasNoHit(hit: HitResult): bool =
  (int32(ord(hit.kind)) and not 1'i32) == 2

func absf(x: float32): float32 =
  cast[float32](cast[uint32](x) and 0x7fffffff'u32)

proc stutterTurn(T: typedesc[GlobalScope], mode: InputMode, client: ClientInstance, amount: float32, unused: float32, roll: bool): float32 {.impl: "ingameplayscreen_stutterTurn".} =
  var x = amount
  let sens = client.getOptions().getSensitivity(mode)
  var interval: float32
  if mode == InputMode.mouse:
    x = x + x
    interval = 0.13333334'f32
  else:
    let f = if sens >= 0.72'f32: 0.72'f32 / sens else: 1.0'f32
    interval = (if roll: 0.13333334'f32 else: 0.2'f32) * f
  let now = getTimeS()
  let dt = now - InGamePlayScreen.stutterLastTime
  InGamePlayScreen.stutterLastTime = now
  var constantTime = false
  if client.getOptions().getStutterConstantTimeMode():
    constantTime = not client.getCameraTargetEntity().isRiding()
  let step = client.getOptions().getVRTapTurningSensitivity() * 60.0'f32
  let ax = absf(x)
  var dir = x
  var last: int32
  block decide:
    if mode != InputMode.mouse and constantTime and not (ax >= 0.0001'f32):
      let held = InGamePlayScreen.stutterAngle
      if absf(held) >= 0.0001'f32 and not roll and not InGamePlayScreen.stutterTurned:
        dir = step
        if not (held > 0.1'f32):
          dir = 0
          if not (held >= -0.1'f32):
            dir = -step
        InGamePlayScreen.stutterAngle = 0
        InGamePlayScreen.stutterLastDir = 0
        last = 0
        break decide
    if not (constantTime or roll):
      last = InGamePlayScreen.stutterLastDir
      break decide
    if mode != InputMode.mouse and not (ax >= 0.0001'f32) and not roll:
      InGamePlayScreen.stutterTime = 0
      InGamePlayScreen.stutterAngle = 0
      InGamePlayScreen.stutterTurned = false
      return 0
    let angle = x + InGamePlayScreen.stutterAngle
    InGamePlayScreen.stutterAngle = angle
    let time = float32(dt) + InGamePlayScreen.stutterTime
    InGamePlayScreen.stutterTime = time
    if not (time >= interval):
      return 0
    let turned = interval / time * angle
    InGamePlayScreen.stutterTurned = true
    InGamePlayScreen.stutterTime = minss(interval * 0.25'f32, time - interval)
    InGamePlayScreen.stutterAngle = angle - turned
    return turned
  var sign = if dir >= -1.1920929e-07'f32: 0'i32 else: -1'i32
  if dir > 1.1920929e-07'f32:
    sign = 1
  let delta = abs(sign - last)
  InGamePlayScreen.stutterLastDir = sign
  InGamePlayScreen.stutterTurned = false
  if (delta == 1 or delta == 2) and mode != InputMode.mouse:
    InGamePlayScreen.stutterAngle = 0
    InGamePlayScreen.stutterTime = 0
    return float32(sign) * step
  let angle = dir + InGamePlayScreen.stutterAngle
  InGamePlayScreen.stutterAngle = angle
  if not (absf(angle) >= step):
    return 0
  let turned = step * (if angle >= 0: 1.0'f32 else: -1.0'f32)
  InGamePlayScreen.stutterAngle = angle - turned
  InGamePlayScreen.stutterTime = 0
  turned

proc construct(self: InGamePlayScreen, game: MinecraftGame, client: ClientInstance) {.impl: "ingameplayscreen_construct".} =
  construct(Screen(self), game, client)
  self.projMatrix = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  self.viewWorldMatrix = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  self.renderSettings = LevelRenderSettings(skyAlpha: 1.0, sky: true)
  self.pickDirection = Vec3(x: 1.0, y: 0, z: 0)
  self.turnDelta = Vec2.ZERO
  self.fullScreenEffectRenderer = newFullScreenEffectRenderer(game.getTextures())

proc destruct(self: InGamePlayScreen) {.impl: "ingameplayscreen_destruct".} =
  self.fullScreenEffectRenderer = nil
  Screen_destruct(self)

proc init(self: InGamePlayScreen, width: int32, height: int32) {.impl: "ingameplayscreen_init".} =
  Screen_init(self, width, height)
  if self.minecraftGame.getLevelRenderer() == nil:
    let level = self.client.getServerData().getLevel()
    self.minecraftGame.setupLevelRendering(level, level.getPrimaryLocalPlayer())
  self.client.getVoiceSystem().switchToGrammar(MCGrammar(1))
  self.setHoloMode()
  if self.shouldPushHUD():
    self.client.getScreenChooser().pushHudScreen()
  self.minecraftGame.registerUpsellScreen()
  let renderer = self.client.getGameRenderer()
  renderer.prepHoloTransforms(0.0, true)
  renderer.unk277 = true

proc setHoloMode(self: InGamePlayScreen) {.impl: "ingameplayscreen_setHoloMode".} =
  self.client.setClientPlayMode(ClientPlayMode(2))

proc updateInGameCursor(self: InGamePlayScreen) {.impl: "ingameplayscreen_updateInGameCursor".} =
  discard

proc applyInput(self: InGamePlayScreen, alpha: float32) {.impl: "ingameplayscreen_applyInput".} =
  if self.client.getInput() == nil:
    return
  let mode = self.client.getInput().getCurrentInputMode()
  let sens = self.client.getOptions().getGameSensitivity(mode)
  let dx = self.turnDelta.x
  let dy = self.turnDelta.y
  self.turnDelta = Vec2.ZERO
  var kind = 0'i32
  if self.client.isRealityFullVRMode() and not self.client.isLivingroomMode():
    kind = int32(ord(self.client.getOptions().getStutterTurn()))
    if self.client.currentInputModeIsGamePadOrMotionController():
      if self.client.getOptions().getVRTapTurn():
        kind += 2
      if self.client.getOptions().getVRRollTurning() or self.rollTurnLatched:
        kind = kind or 4
  if self.client.getLocalPlayer() != nil and
      (not self.client.isShowingMenu() or mode == InputMode.touch):
    let f = 0.6'f32 * sens + 0.2'f32
    let g = (sens * 5760.0'f32 + 1920.0'f32) * f * f
    let ax = dx * g
    let ay = g * dy

    case kind
    of 1:
      self.applyInput_Stutter(mode, 0, ay, 0)
    of 2, 3:
      if self.stickTurning and not self.wasStickTurning:
        self.applyInput_DirectRoll(mode, ax, 0, 0)
        self.applyInput_StepSoundTimeLimited(ay)
    of 4:
      if self.stickTurning and self.wasStickTurning:
        self.applyInput_DirectRoll(mode, ax, 0, 0)
    of 5:
      self.applyInput_StutterRoll(mode, ax, 0, 0)
    of 6:
      if self.stickTurning:
        self.applyInput_DirectRoll(mode, ax, 0, 0)
        if not self.wasStickTurning:
          self.applyInput_StepSoundTimeLimited(ay)
    of 7:
      self.applyInput_StutterDirectRoll(mode, ax, 0, 0)
    else:
      self.applyInput_Standard(mode, ax, ay, alpha)
  self.wasStickTurning = self.stickTurning
  if self.client.getServerData().getTimer()[].stepping():
    self.accumDelta = Vec2(x: 0, y: 0)
  self.client.getLocalPlayer().localPlayerRenderFrequencyMove(alpha)

proc applyInput_Stutter(self: InGamePlayScreen, mode: InputMode, a1: float32, a2: float32, a3: float32) {.impl: "ingameplayscreen_applyInputStutter".} =
  let player = self.client.getLocalPlayer()
  var turn: float32
  if self.stickTurning:
    turn = self.rollTurn * Math.RADDEG
  else:
    turn = GlobalScope.stutterTurn(mode, self.client, a2 * 0.15'f32, 0'f32, false)
  player.localPlayerTurn(Vec2(x: 0, y: turn))
  self.localPlayerTurned(turn)
  if absf(turn) > 1.1920929e-07'f32:
    self.client.getGameRenderer().unk276 = true
    self.applyInput_StepSound(turn)

proc applyInput_DirectRoll(self: InGamePlayScreen, mode: InputMode, a1: float32, a2: float32, a3: float32) {.impl: "ingameplayscreen_applyInputDirectRoll".} =
  let scale = if self.client.getOptions().getVRLivingRoomMode(): 2.0'f32 else: 1.0'f32
  let roll = self.rollTurn * Math.RADDEG
  self.rollTurn = 0
  self.client.getLocalPlayer().localPlayerTurn(Vec2(x: scale * a1, y: roll))
  self.localPlayerTurned(roll)
  self.client.getGameRenderer().unk276 = true

proc applyInput_StepSoundTimeLimited(self: InGamePlayScreen, a0: float32) {.impl: "ingameplayscreen_applyInputStepSoundTimeLimited".} =
  let now = getTimeS()
  if now - InGamePlayScreen.stepSoundLastTime > 0.2:
    self.applyInput_StepSound(a0)
    InGamePlayScreen.stepSoundLastTime = now

proc applyInput_StutterRoll(self: InGamePlayScreen, mode: InputMode, a1: float32, a2: float32, a3: float32) {.impl: "ingameplayscreen_applyInputStutterRoll".} =
  let scale = if self.client.getOptions().getVRLivingRoomMode(): 1.0'f32 else: 2.0'f32
  let player = self.client.getLocalPlayer()
  let turn = GlobalScope.stutterTurn(mode, self.client, Math.RADDEG * self.rollTurn, 0'f32, true)
  self.rollTurn = 0
  player.localPlayerTurn(Vec2(x: scale * a1, y: turn))
  self.localPlayerTurned(turn)
  if absf(turn) > 1.1920929e-07'f32:
    self.client.getGameRenderer().unk276 = true
    let now = getTimeS()
    if now - InGamePlayScreen.stepSoundLastTime > 0.2:
      self.applyInput_StepSound(turn)
      InGamePlayScreen.stepSoundLastTime = now

proc applyInput_StutterDirectRoll(self: InGamePlayScreen, mode: InputMode, a1: float32, a2: float32, a3: float32) {.impl: "ingameplayscreen_applyInputStutterDirectRoll".} =
  let scale = if self.client.getOptions().getVRLivingRoomMode(): 2.0'f32 else: 1.0'f32
  let player = self.client.getLocalPlayer()
  let turn = GlobalScope.stutterTurn(mode, self.client, Math.RADDEG * self.rollTurn, 0'f32, true)
  self.rollTurn = 0
  player.localPlayerTurn(Vec2(x: scale * a1, y: turn))
  self.localPlayerTurned(turn)
  if absf(turn) > 1.1920929e-07'f32:
    self.client.getGameRenderer().unk276 = true
    let now = getTimeS()
    if now - InGamePlayScreen.stepSoundLastTime > 0.2:
      self.applyInput_StepSound(turn)
      InGamePlayScreen.stepSoundLastTime = now

proc applyInput_Standard(self: InGamePlayScreen, mode: InputMode, a1: float32, a2: float32, a3: float32) {.impl: "ingameplayscreen_applyInputStandard".} =
  self.accumDelta.x = self.accumDelta.x + a1
  self.accumDelta.y = self.accumDelta.y + a2
  let turn = Vec2(x: a1 * 0.3'f32 * (if mode == InputMode.gamePad: 0.8'f32 else: 1.0'f32), y: a2 * 0.3'f32)
  var add: float32
  if mode == InputMode.touch:
    let now = float32(self.ticks) + a3
    let dt = minss(now - self.lastSmoothTime, 3.0'f32)
    self.lastSmoothTime = now
    let smooth = Vec2(x: dt * (self.smoothDelta.x * 0.15'f32), y: dt * (self.smoothDelta.y * 0.15'f32))
    if not (smooth.y * smooth.y + smooth.x * smooth.x >= 900.0'f32):
      self.client.getLocalPlayer().localPlayerTurn(smooth)
      self.localPlayerTurned(smooth.y)
    add = Vec2.ZERO.y
  else:
    var turned = turn.y
    var amount: float32
    if self.client.isRealityFullVRMode() and self.stickTurning:
      amount = Math.RADDEG * self.rollTurn
      self.accumDelta.y = amount
    else:
      amount = self.accumDelta.y
      turned = 0
    add = amount * 0.15'f32
    self.client.getLocalPlayer().localPlayerTurn(turn)
    self.localPlayerTurned(turned)
  self.totalTurn.x = add + self.totalTurn.x
  self.totalTurn.y = self.totalTurn.y + turn.y
  if self.client.isRealityFullVRMode() and self.stickTurning:
    self.client.getGameRenderer().unk276 = true

proc applyInput_StepSound(self: InGamePlayScreen, a0: float32) {.impl: "ingameplayscreen_applyInputStepSound".} =
  if not self.client.getOptions().getStutterTurnSound():
    return
  let amount = absf(a0)
  if not (amount > 1.0'f32):
    return
  let renderer = self.client.getLevelRenderer().getLevelRendererPlayer()
  let player = self.client.getLocalPlayer()
  let volume = maxss(minss(amount * 0.06666667'f32, 1.0'f32), 0.3'f32) * 0.2'f32
  renderer.playSound(player, EntityLocation(3), "vr.stutterturn", volume, 1.0)

proc preRenderUpdate(self: InGamePlayScreen, context: var RenderGraphContext) {.impl: "ingameplayscreen_preRenderUpdate".} =
  discard

proc render(self: InGamePlayScreen, context: var ScreenContext) {.impl: "ingameplayscreen_render".} =
  let level = self.client.getGameRenderer().level
  let player = self.client.getLocalPlayer()
  if level != nil and player != nil and level.isPlayerSuspended(player):
    return
  let levelRenderer = self.client.getLevelRenderer()
  let camera = self.client.getCameraEntity()
  if levelRenderer != nil and camera != nil:
    self.renderLevelPrep(context, levelRenderer, camera)
    self.preLevelRender(context)
    self.screenSetupCleanup.setupScreen(context)
    self.renderLevel(context)
    self.screenSetupCleanup.cleanupScreen(context)
    self.postLevelRender(context)

proc postRenderUpdate(self: InGamePlayScreen, context: var RenderGraphContext) {.impl: "ingameplayscreen_postRenderUpdate".} =
  discard

proc tick(self: InGamePlayScreen, a0: int32, a1: int32) {.impl: "ingameplayscreen_tick".} =
  if a0 == a1:
    let count = float32(a0 + 1)
    let dx = self.accumDelta.x
    let px = pow(absf(dx), 1.2'f32)
    let scale = 0.4'f32 / count
    let sx = px * scale
    self.smoothDelta.x = if dx < 0: -sx else: sx
    let dy = self.accumDelta.y
    let py = pow(absf(dy), 1.2'f32)
    let sy = scale * py
    self.smoothDelta.y = if dy < 0: -sy else: sy
    self.accumDelta = Vec2(x: 0, y: 0)
  self.ticks += 1

proc isShowingMenu(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_isShowingMenu".} =
  false

proc onFocusGained(self: InGamePlayScreen) {.impl: "ingameplayscreen_onFocusGained".} =
  discard

proc renderGameBehind(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_renderGameBehind".} =
  true

proc renderOnlyWhenTopMost(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_renderOnlyWhenTopMost".} =
  false

proc isModal(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_isModal".} =
  true

proc shouldStealMouse(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_shouldStealMouse".} =
  int32(self.client.getInput().getCurrentInputMode()) != 2

proc handleDirection(self: InGamePlayScreen, direction: DirectionId, x: float32, y: float32) {.impl: "ingameplayscreen_handleDirection".} =
  if int32(direction) == 1:
    self.turnDelta.y = self.turnDelta.y + x
    self.turnDelta.x = self.turnDelta.x + y
  let fullVR = self.client.isRealityFullVRMode()
  if int32(direction) != 3 or not fullVR:
    return
  let lastX = self.lastStick.x
  let lastY = self.lastStick.y
  let towardX = if x > 0: not (x >= lastX) else: x > lastX
  let sx = if towardX: x else: lastX
  let towardY = if y > 0: y > lastY else: not (y >= lastY)
  let sy = if towardY: y else: lastY
  self.lastStick = Vec2(x: x, y: y)
  self.rollTurn = 0
  self.stickTurning = false
  let mode = self.client.getInput().getCurrentInputMode()
  let magSq = y * y + x * x
  let pushedUp = sy >= 0.5'f32 and not (absf(sx) >= 0.5'f32)
  let mag = sqrt(magSq)
  if not self.client.isLivingroomMode():
    if self.client.getHoloInput().isFeatureEnabled(0x1000):
      if self.rollTurnLatched:
        self.rollTurnLatched = mag >= 0.5'f32
      elif not self.wasStickTurning:
        if not self.client.getOptions().getVRRollTurning() and not self.client.getOptions().getVRTapTurn():
          self.rollTurnLatched = mag >= 0.5'f32 and not self.stickWasOut and pushedUp
    var turnAround = false
    var roll = false
    if mode != InputMode.mouse:
      if not self.rollTurnLatched:
        if self.client.getOptions().getVR180Turning():
          let rollOption = self.client.getOptions().getVRRollTurning()
          if not (sy >= -0.5'f32) and not rollOption:
            turnAround = not (absf(sx) >= 0.35'f32)
      roll = self.client.getOptions().getVRRollTurning() or self.rollTurnLatched
    let tap = self.client.getOptions().getVRTapTurn()
    block stick:
      if not roll and not tap:
        if turnAround:
          self.stickTurning = true
          self.rollTurn = if self.wasStickTurning: 0'f32 else: Math.PI
          self.rollTurnSmoothed = 0
        else:
          self.rollTurnLatched = false
        break stick
      if not (magSq >= 0.8'f32):
        self.lastStickDir = Vec3.ZERO
        break stick
      var dir: Vec3
      if mag >= 0.0001'f32:
        let inv = 1.0'f32 / mag
        dir = Vec3(x: x * inv, y: y * inv, z: 0)
      else:
        dir = Vec3.ZERO
      self.stickTurning = true
      if self.client.getOptions().getVRTapTurn() and not self.wasStickTurning:
        var angle = arccos(maxsd(minsd(float64(dir.y), 1.0), -1.0))
        if not (dir.x >= 0):
          angle = -angle
        self.rollTurn = float32(angle * float64(self.client.getOptions().getVRTapTurningSensitivity()))
      elif roll:
        let last = self.lastStickDir
        if last.z * last.z + last.x * last.x + last.y * last.y >= 0.0001'f32:
          let dot = last.z * dir.z + last.x * dir.x + last.y * dir.y
          var angle = arccos(maxsd(minsd(float64(dot), 1.0), -1.0))
          if last.x * dir.y - last.y * dir.x > 0:
            angle = -angle
          let sens = self.client.getOptions().getVRRollTurningSensitivity()
          let turn = self.rollTurnSmoothed * 0.3'f32 + float32(angle * float64(sens)) * 0.7'f32
          self.rollTurn = turn
          self.rollTurnSmoothed = turn
      self.lastStickDir = dir
  self.stickWasOut = mag >= 0.5'f32

proc renderLevelPrep(self: InGamePlayScreen, context: var ScreenContext, renderer: LevelRenderer, camera: Entity) {.impl: "ingameplayscreen_renderLevelPrep".} =
  if self.client.getCameraTargetEntity() == nil:
    let player = self.client.getLocalPlayer()
    if player == nil:
      return
    self.client.setCameraTargetEntity(player)
  let alpha = context.uiScreenContext.unkc
  renderer.getLevelRendererPlayer().setupCamera(context.camera[], alpha)
  self.saveMatrices()
  var view = FrustumAndOrigin(frustum: initFrustumData())
  var cull = FrustumAndOrigin(frustum: initFrustumData())
  self.prepareCuller(view.frustum, cull.frustum)
  let origin = camera.getInterpolatedPosition(alpha)
  cull.origin = origin
  view.origin = origin
  var useCull = 0'i32
  if not self.client.getHoloInput().separateEyePasses():
    useCull = int32(ord(self.client.isLivingroomMode())) xor 1
  let radius = self.client.getLocalPlayer().getViewBlockRadius()
  let vr = self.client.getHoloInput().isVRMode()
  var otherCamera = false
  if not self.client.isHoloRealityMode():
    otherCamera = camera.getEntityTypeId() != 0x13e
  var sun = 1.0'f32
  if self.client.getOptions().getStereoRendering() and not self.client.isLivingroomMode():
    sun = self.client.getHoloInput().unk280.y
  var params = LevelRenderPreRenderUpdateParameters(frustum: addr view, cullFrustum: addr cull,
    viewRadius: radius, unk24: int32(ord(vr)) xor 1, region: camera.getRegion(), unk30: useCull,
    unk34: int32(ord(otherCamera)) xor 1, sunIntensity: sun, renderDistanceScale: 1.0)
  renderer.getLevelRendererPlayer().preRenderUpdate(context, params)
  let gameRenderer = self.client.getGameRenderer()
  gameRenderer.prepHoloTransforms(alpha, true)
  gameRenderer.unk277 = true
  self.pick(alpha)
  self.updateInGameCursor()

proc pick(self: InGamePlayScreen, alpha: float32) {.impl: "ingameplayscreen_pick".} =
  let level = self.client.getGameRenderer().level
  if level == nil:
    return
  if self.client.getCameraTargetEntity() == nil:
    return
  if not self.client.getCameraTargetEntity().isAlive():
    return
  let range = self.getPickRange()
  var freeformPos = Vec3(x: 0, y: 0, z: 0)
  var freeform = false
  if self.client.getInput() != nil:
    freeform = self.client.getInput().useFreeformPickDirection()
  let arvr = self.client.isARVRClient()
  let camera = self.client.getCameraEntity()
  let player = self.client.getLocalPlayer()
  var picked: bool
  if freeform or arvr:
    picked = self.updateFreeformPickDirection(alpha, freeformPos, self.pickDirection)
  else:
    var liquid = false
    let selected = player.getSelectedItem()
    if selected.valid and selected.item != nil and not selected[].isNull():
      liquid = player.getSelectedItem()[].isLiquidClipItem()
    let start = camera.getInterpolatedPosition(alpha)
    let region = camera.getRegion()
    let view = camera.getViewVector(alpha)
    let stop = Vec3(x: view.x * range + start.x, y: view.y * range + start.y, z: view.z * range + start.z)
    let builder = player.isWorldBuilder()
    level.getHitResult() = region.clip(start, stop, liquid, false, 200, builder)
    self.pickDirection = camera.getViewVector(alpha)
    picked = true
  var box = camera.aabb
  var origin = camera.getInterpolatedPosition(alpha)
  if self.client.isARVRClient() and picked:
    origin = freeformPos
    box.expand(origin)
  var reach = range
  var blockDist = range
  if not level.getHitResult().hasNoHit():
    let hit = level.getHitResult()
    let dx = origin.x - hit.pos.x
    let dy = origin.y - hit.pos.y
    let dz = origin.z - hit.pos.z
    blockDist = sqrt(dz * dz + dx * dx + dy * dy)
    reach = blockDist
  var survivalLimit = false
  if player.isCreative():
    reach = if not (blockDist >= 7.0'f32): blockDist else: 7.0'f32
  else:
    if blockDist > 3.0'f32:
      reach = 3.0
      survivalLimit = true
      blockDist = 3.0
    if self.client.getOptions().getPlayerViewPerspective() != 0:
      reach = blockDist + self.client.getLevelRenderer().getLevelRendererPlayer().getCurrentCameraDist()
  let sweep = Vec3(x: self.pickDirection.x * range, y: self.pickDirection.y * range, z: self.pickDirection.z * range)
  let stop = Vec3(x: sweep.x + origin.x, y: sweep.y + origin.y, z: sweep.z + origin.z)
  let search = box.expanded(sweep).grow(Vec3(x: 1.0, y: 1.0, z: 1.0))
  let entities = camera.getRegion().getEntities(camera, search)
  var hitPos = Vec3(x: 0, y: 0, z: 0)
  var blockFallback = true
  block entityPick:
    if entities[].len == 0:
      break entityPick
    var target: Entity = nil
    var best = 0'f32
    var i = 0
    while true:
      let entity = entities[][i]
      block one:
        if not entity.isPickable() or player.getRide() == entity:
          break one
        let border = entity.getPickRadius()
        var hit = initHitResult()
        var entityBox = initAABB()
        if entity.subBBs.len == 0:
          entityBox = entity.aabb.grow(Vec3(x: border, y: border, z: border))
          hit = entityBox.clip(origin, stop)
        else:
          var nearest = 3.4028235e38'f32
          for sub in entity.subBBs:
            entityBox = sub.grow(Vec3(x: border, y: border, z: border))
            let subHit = entityBox.clip(origin, stop)
            if not subHit.hasNoHit():
              let dx = subHit.pos.x - origin.x
              let dy = subHit.pos.y - origin.y
              let dz = subHit.pos.z - origin.z
              let dist = sqrt(dz * dz + dx * dx + dy * dy)
              if not (dist >= nearest):
                hit = subHit
                nearest = dist
        if entityBox.contains(origin):
          if best >= 0:
            hitPos = origin
            best = 0
            target = entity
          break one
        if hit.hasNoHit():
          break one
        let shown = border + 0.01'f32
        entity.setLastHitBB(hit.pos, Vec3(x: shown, y: shown, z: shown))
        let dx = hit.pos.x - origin.x
        let dy = hit.pos.y - origin.y
        let dz = hit.pos.z - origin.z
        let dist = sqrt(dz * dz + dx * dx + dy * dy)
        if (best < 0 or best > 0) and dist >= best:
          break one
        if entity == player.ride and self.client.isARVRClient():
          if best < 0 or best > 0:
            break one
          hitPos = origin
        else:
          hitPos = hit.pos
          best = dist
        target = entity
      i += 1
      if not (i < entities[].len):
        break
    if survivalLimit and target != nil:
      let dx = hitPos.x - origin.x
      let dy = hitPos.y - origin.y
      let dz = hitPos.z - origin.z
      if sqrt(dz * dz + dx * dx + dy * dy) > 3.0'f32:
        level.getHitResult().kind = hrtNoHit
        level.getHitResult().entity = nil
        break entityPick
    if target == nil:
      break entityPick
    blockFallback = false
    if 0.1'f32 + best >= reach:
      if self.client.isHoloRealityMode() or self.client.isLivingroomMode():
        let hit = level.getHitResult()
        let dx = origin.x - hit.pos.x
        let dy = origin.y - hit.pos.y
        let dz = origin.z - hit.pos.z
        if sqrt(dz * dz + dx * dx + dy * dy) > best:
          level.getHitResult() = initHitResult(target, hitPos)
          level.getHitResult().setOutOfRange()
    else:
      level.getHitResult() = initHitResult(target, hitPos)
      if self.client.isHoloRealityMode() or self.client.isLivingroomMode():
        if not target.isRider(player):
          target.unkbc0 = true
  if blockFallback:
    if picked and level.getHitResult().hasNoHit():
      if -0.7'f32 > self.pickDirection.y:
        let below = Vec3(x: origin.x, y: origin.y + -2.0'f32, z: origin.z)
        var hit = camera.getRegion().clip(origin, below, false, false, 200, false)
        if not hit.hasNoHit():
          hit.indirectHit = true
          let dirX = self.pickDirection.x
          let dirZ = self.pickDirection.z
          let zFace = int8(ord(not (0 > dirZ)))
          let xFace = int8(ord(not (0 > dirX)))
          hit.face = if absf(dirX) > absf(dirZ): xFace or 4 else: zFace or 2
          level.getHitResult() = hit
    elif level.getHitResult().kind == hrtEntity:
      level.getHitResult().kind = hrtNoHit
      level.getHitResult().entity = nil
  if level.getHitResult().hasNoHit():
    return
  var point: Vec3
  if level.getHitResult().kind == hrtTile:
    let corner = initVec3(level.getHitResult().blockPos)
    point = Vec3(x: corner.x + 0.5'f32, y: corner.y + 0.5'f32, z: 0.5'f32 + corner.z)
  else:
    point = level.getHitResult().pos
  if not (camera.distanceToSqr(point) > range * range):
    if self.client.getOptions().getPlayerViewPerspective() == 0:
      return
    let look = camera.getViewVector2(1.0)
    let ahead = look.x * point.x
    let side = look.y * point.z
    let eyeX = camera.getPos().x
    let eye = look.y * camera.getPos().z + eyeX * look.x
    if float64(side + ahead - eye) >= -0.1:
      return
  level.getHitResult().kind = hrtNoHit

proc renderLevel(self: InGamePlayScreen, context: var ScreenContext) {.impl: "ingameplayscreen_renderLevel".} =
  let levelRenderer = self.client.getLevelRenderer()
  let camera = self.client.getCameraEntity()
  if levelRenderer != nil and camera != nil:
    self.renderedFramedItems(context, levelRenderer, camera)

proc preLevelRender(self: InGamePlayScreen, context: var ScreenContext) {.impl: "ingameplayscreen_preLevelRender".} =
  discard

proc postLevelRender(self: InGamePlayScreen, context: var ScreenContext) {.impl: "ingameplayscreen_postLevelRender".} =
  discard

proc shouldRenderFirstPersonObjects(self: InGamePlayScreen, renderer: LevelRenderer): bool {.impl: "ingameplayscreen_shouldRenderFirstPersonObjects".} =
  if self.isHoloViewer():
    return false
  if self.client.isHoloRealityMode() and self.client.isVRTransitioning():
    return false
  if self.client.getOptions().getPlayerViewPerspective() != 0:
    return false
  if self.client.getOptions().getHideItemInHand():
    return false
  if self.client.getCameraTargetEntity() == nil:
    return false
  self.client.getCameraTargetEntity().hasCategory(EntityCategory(1))

proc isVRTransitioning(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_isVRTransitioning".} =
  self.client.isHoloRealityMode() and self.client.isVRTransitioning()

proc renderedFramedItems(self: InGamePlayScreen, context: var ScreenContext, renderer: LevelRenderer, camera: Entity) {.impl: "ingameplayscreen_renderedFramedItems".} =
  let alpha = context.uiScreenContext.unkc
  let firstPerson = self.shouldRenderFirstPersonObjects(renderer)
  if firstPerson:
    self.renderFirstPerson3DObjects(renderer, alpha)
  self.renderSettings.fog = renderer.getLevelRendererPlayer().getForceFog(camera)
  self.renderSettings.unk0 = if self.client.isRealityFullVRMode(): 1.0'f32 else: 0'f32
  self.renderSettings.skyAlpha = if self.client.isRealityFullVRMode(): 0.6'f32 else: 1.0'f32
  self.renderSettings.unk8 = self.client.getOptions().getFancyGraphics()
  self.renderSettings.particles = true
  self.renderSettings.holographicCursor = true
  self.renderSettings.shadows = self.client.getOptions().getFancyGraphics()
  self.renderSettings.weather = true
  self.renderSettings.nameTags = not self.client.getOptions().getHideGui()
  if self.client.isRealityFullVRMode():
    self.renderSettings.vrHitFlash = self.client.getOptions().getVRUsesRedFlashForHitEffect()
  else:
    self.renderSettings.vrHitFlash = false
  self.renderSettings.entityEffects = true
  if self.client.getLocalPlayer() != nil:
    self.renderSettings.insideCubes = not self.client.getLocalPlayer().abilities.getBool(Abilities.NOCLIP)
  self.renderSettings.sky = self.client.getOptions().getFancySkies()
  let level = self.client.getGameRenderer().level
  var canPick = false
  if not camera.hasCategory(EntityCategory(1)):
    renderer.getLevelRendererPlayer().clearDestroyProgress()
  else:
    let showing = self.client.isShowingMenu()
    canPick = not showing
    let player = renderer.getLevelRendererPlayer()
    if showing:
      player.clearDestroyProgress()
    else:
      player.updateDestroyProgress()
  renderer.renderLevel(context, self.renderSettings)
  if self.client.isHoloRealityMode():
    let transitioning = self.client.isVRTransitioning()
    canPick = canPick and not transitioning
  if canPick and self.client.allowPicking():
    let region = camera.getRegion()
    let player = renderer.getLevelRendererPlayer()
    player.renderHitSelect(region, level.getHitResult().blockPos, alpha, true, self.renderSettings.unk8)
  if firstPerson:
    self.renderTransparentFirstPerson3DObjects(renderer, alpha)
  self.renderItemActivationAnimation(self.client.getLocalPlayer(), alpha)

proc renderItemActivationAnimation(self: InGamePlayScreen, player: LocalPlayer, alpha: float32) {.impl: "ingameplayscreen_renderItemActivationAnimation".} =
  if player == nil:
    return
  let item = player.getActivatedItem()
  let ticks = player.getItemActivationTicks()
  let offsetX = player.getItemActivationOffsetX()
  let offsetY = player.getItemActivationOffsetY()
  let width = float32(self.client.getScreenWidth())
  let height = float32(self.client.getScreenHeight())
  if item[].isNull() or ticks <= 0:
    return
  var proj = MatrixStack.Projection.push()
  var view = MatrixStack.View.pushIdentity()
  var ortho: Matrix
  ortho.m[0] = 4.0'f32 / width
  ortho.m[5] = -3.0769231'f32 / height
  ortho.m[10] = cast[float32](0xba2ec33e'u32)
  ortho.m[12] = -1.0
  ortho.m[13] = -0.35'f32 * height / (-0.65'f32 * height)
  ortho.m[14] = -1.0
  ortho.m[15] = 1.0
  proj.assign(ortho)
  var world = MatrixStack.World.push()
  let icon = item[].getIcon(0, false)
  var mat = world.deref()
  let length = LocalPlayer.ITEM_ACTIVATION_ANIMATION_LENGTH
  let t = (float32(length - ticks) + alpha) / float32(length)
  let t2 = t * t
  let angle = (((10.25'f32 * t2 + 25.5'f32) * t2 + 4.0'f32) * t + t2 * -13.8'f32 + t2 * t2 * -24.95'f32) * Math.PI
  let quarterW = width * 0.25'f32
  let quarterH = height * 0.25'f32
  let scale = Math.mSinScale
  let wobble = absf(Math.mSin[ftoi((scale + scale) * angle) and 0xffff])
  let moveX = float32(offsetX) * quarterW * wobble + quarterW
  let moveY = wobble * (float32(offsetY) * quarterH) + quarterH
  for i in 0 .. 3:
    mat.m[12 + i] = mat.m[8 + i] * -50.0'f32 + moveX * mat.m[i] + mat.m[12 + i] + moveY * mat.m[4 + i]
  let spinIndex = ftoi(angle * scale) and 0xffff
  let spin = Math.mSin[spinIndex]
  mat = world.deref()
  let grow = spin * 175.0'f32 + 50.0'f32
  for i in 0 .. 3:
    mat.m[i] = mat.m[i] * grow
    mat.m[4 + i] = -grow * mat.m[4 + i]
    mat.m[8 + i] = mat.m[8 + i] * grow
  glmRotate(world.deref()[], absf(Math.mSin[spinIndex]) * 720.0'f32, 0.0, 1.0, 0.0)
  let swayIndex = ftoi(t * 8.0'f32 * Math.mSinScale + 16384.0'f32) and 0xffff
  glmRotate(world.deref()[], Math.mSin[swayIndex] * 6.0'f32, 1.0, 0.0, 0.0)
  glmRotate(world.deref()[], Math.mSin[swayIndex] * 6.0'f32, 0.0, 0.0, 1.0)
  let u0 = icon.u0
  let v0 = icon.v0
  let u1 = icon.u1
  let v1 = icon.v1
  let tess = Tessellator.instance
  tess.begin(4)
  tess.normal(Vec3(x: -Vec3.UNIT_Z.x, y: -Vec3.UNIT_Z.y, z: -Vec3.UNIT_Z.z))
  tess.vertexUV(0.5, 0.75, 0.0, u0, v0)
  tess.vertexUV(0.5, -0.25, 0.0, u0, v1)
  tess.vertexUV(-0.5, -0.25, 0.0, u1, v1)
  tess.vertexUV(-0.5, 0.75, 0.0, u1, v0)
  EntityRenderDispatcher.getInstance().getRenderer(EntityRendererId(4)).setupShaderParameters(1.0, Color.NIL, false)
  let texture = ItemRenderer.getGraphics(item[])
  tess.draw(ItemRenderer.getInstance().getTransparentEntityMaterial(), texture)
  discard tess.`end`(nil, false)
  destruct(world)
  destruct(view)
  destruct(proj)

proc prepareCuller(self: InGamePlayScreen, a0: var FrustumData, a1: var FrustumData) {.impl: "ingameplayscreen_prepareCuller".} =
  let shift = MceGlobalConstantBuffers.instance.worldConstantsHolographic.getLeftShiftMat()
  let top = MatrixStack.View.getTop()[]
  var shifted = MatrixStack.View.push()
  shifted.assign(glmMul(shift, top))
  let frustum = Frustum.getFrustum(MatrixStack.Projection.top()[], MatrixStack.View.top()[], MatrixStack.World.top()[])
  a1.planes = frustum.planes
  a0.planes = frustum.planes
  destruct(shifted)

proc localPlayerTurned(self: InGamePlayScreen, angle: float32) {.impl: "ingameplayscreen_localPlayerTurned".} =
  discard

proc getPickRange(self: InGamePlayScreen): float32 {.impl: "ingameplayscreen_getPickRange".} =
  let gameMode = self.client.getServerData().getGameMode()
  let player = self.client.getLocalPlayer()
  let mode = self.client.getInput().getCurrentInputMode()
  let vr = self.client.getHoloInput().isVRMode()
  gameMode.getPickRange(player, mode, vr)

proc shouldPushHUD(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_shouldPushHUD".} =
  true

proc updateFreeformPickDirection(self: InGamePlayScreen, alpha: float32, a1: var Vec3, a2: var Vec3): bool {.impl: "ingameplayscreen_updateFreeformPickDirection".} =
  if not self.client.allowPicking():
    InGamePlayScreen.shTicks = 1
    return false
  let level = self.client.getGameRenderer().level
  let camera = self.client.getCameraEntity()
  let pointerX = self.client.getGameRenderer().pointerX
  let pointerY = self.client.getGameRenderer().pointerY
  let pos = camera.getInterpolatedPosition(alpha)
  let perspective = self.client.getOptions().getPlayerViewPerspective()
  InGamePlayScreen.shTicks = -1
  let width = float32(self.client.getScreenWidth())
  let height = float32(self.client.getScreenHeight())
  let fromBottom = float32(self.client.getScreenHeight() - int32(pointerY))
  let m = GlobalScope.glmInverse(glmMul(self.projMatrix, self.viewWorldMatrix)).m
  let fx = float32(pointerX) / width
  let fy = fromBottom / height
  let nx = fx + -1.0'f32 + fx
  let ny = -1.0'f32 + fy + fy
  let farW = 1.0'f32 / (m[3] * nx + m[11] + m[15] + m[7] * ny)
  let farX = (m[0] * nx + m[8] + m[12] + m[4] * ny) * farW + pos.x
  let farY = (m[1] * nx + m[9] + m[13] + m[5] * ny) * farW + pos.y
  let farZ = farW * (m[2] * nx + m[10] + m[14] + m[6] * ny) + pos.z
  let nearW = 1.0'f32 / (ny * m[7] + nx * m[3] - m[11] + m[15])
  let nearX = (m[4] * ny + m[0] * nx - m[8] + m[12]) * nearW + pos.x
  let nearY = (m[5] * ny + m[1] * nx - m[9] + m[13]) * nearW + pos.y
  let nearZ = nearW * (m[6] * ny + m[2] * nx - m[10] + m[14]) + pos.z
  var dx = farX - nearX
  var dy = farY - nearY
  var dz = farZ - nearZ
  a1 = Vec3(x: nearX, y: nearY, z: nearZ)
  let length = sqrt(dz * dz + dx * dx + dy * dy)
  if length >= 0.0001'f32:
    let inv = 1.0'f32 / length
    dx = dx * inv
    dy = dy * inv
    dz = dz * inv
  else:
    dx = Vec3.ZERO.x
    dy = Vec3.ZERO.y
    dz = Vec3.ZERO.z
  a2 = Vec3(x: dx, y: dy, z: dz)
  let start = Vec3(x: nearX, y: nearY, z: nearZ)
  let stop = Vec3(x: nearX + dx * 12.0'f32, y: nearY + dy * 12.0'f32, z: nearZ + dz * 12.0'f32)
  let region = camera.getRegion()
  let liquid = self.shouldClipLiquids()
  level.getHitResult() = region.clip(start, stop, liquid, false, 200, false)
  if perspective != 0 and not level.getHitResult().hasNoHit():
    if camera.distanceToSqr(level.getHitResult().pos) > 144.0'f32:
      level.getHitResult().kind = hrtNoHit
  true

proc saveMatrices(self: InGamePlayScreen) {.impl: "ingameplayscreen_saveMatrices".} =
  self.projMatrix = MatrixStack.Projection.top()[]
  self.viewWorldMatrix = glmMul(MatrixStack.View.top()[], MatrixStack.World.top()[])
  self.client.getGameRenderer().headTransform = MatrixStack.View.top()[]
  self.client.getGameRenderer().unk190 = self.projMatrix
  let head = self.client.getHoloInput().getTransform(TransformSpace(1), TransformSpace(2), TransformSpace(0))
  let viewHead = glmMul(MatrixStack.View.top()[], head)
  self.client.getGameRenderer().unk150 = viewHead

proc renderFirstPerson3DObjects(self: InGamePlayScreen, renderer: LevelRenderer, alpha: float32) {.impl: "ingameplayscreen_renderFirstPerson3DObjects".} =
  let context = MceRenderContextImmediate.get()
  let depthRange = context[].getDepthRange()
  if not self.client.getOptions().getStereoRendering():
    context[].setDepthRange(0.0, 0.1)
  let target = self.client.getCameraTargetEntity()
  var location = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  if self.client.isHoloRealityMode():
    self.computeFirstPerson3dObjectLocationForVR(location)
  else:
    location = GlobalScope.glmInverse(MatrixStack.View.top()[])
  var world = MatrixStack.World.push(location)
  self.client.getLevelRenderer().getLevelRendererPlayer().bobHurt(`*`(world)[], alpha)
  self.renderItemInHand(Player(target), false, alpha)
  context[].setDepthRange(depthRange.x, depthRange.y)
  destruct(world)

proc computeFirstPerson3dObjectLocationForVR(self: InGamePlayScreen, matrix: var Matrix) {.impl: "ingameplayscreen_computeFirstPerson3dObjectLocationForVR".} =
  let p = self.client.getHoloInput().unk204
  let t = self.client.getHoloInput().getTransform(TransformSpace(2), TransformSpace(0xf), TransformSpace(10)).m
  var gaze = Vec3(
    x: t[8] * p.z + t[0] * p.x + t[4] * p.y + t[12],
    y: t[9] * p.z + t[1] * p.x + t[5] * p.y + t[13],
    z: p.z * t[10] + p.x * t[2] + p.y * t[6] + t[14])
  var headLocked = ScreenSetupCleanupHelper.computeGazeToHeadLockedRotation(self.client, gaze, 50.0, 70.0)
  let hand = self.client.getHoloInput().getTransformTranslation(TransformSpace(0x10), TransformSpace(0xf), TransformSpace(0))
  headLocked.m[12] = hand.x
  headLocked.m[13] = hand.y
  headLocked.m[14] = hand.z
  for i in 0 .. 2:
    headLocked.m[8 + i] = -headLocked.m[8 + i]
  for i in 0 .. 2:
    headLocked.m[i] = -headLocked.m[i]
  let headToWorld = self.client.getHoloInput().getTransform(TransformSpace(0xf), TransformSpace(2), TransformSpace(0xe))
  var offset = Vec3(x: 0, y: 0, z: 0)
  self.client.getHoloInput().getItemInHandOffset(offset)
  var local = Matrix.IDENTITY
  local.m[12] = offset.x
  local.m[13] = offset.y
  local.m[14] = offset.z
  matrix = glmMul(glmMul(headToWorld, headLocked), local)

proc renderTransparentFirstPerson3DObjects(self: InGamePlayScreen, renderer: LevelRenderer, alpha: float32) {.impl: "ingameplayscreen_renderTransparentFirstPerson3DObjects".} =
  let target = Player(self.client.getCameraTargetEntity())
  if target.isLocalPlayer():
    var location = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
    if self.client.isHoloRealityMode():
      self.computeFirstPerson3dObjectLocationForVR(location)
    else:
      location = GlobalScope.glmInverse(MatrixStack.View.top()[])
    var hand = MatrixStack.World.push(location)
    self.client.getLevelRenderer().getLevelRendererPlayer().bobHurt(`*`(hand)[], alpha)
    self.renderItemInHand(target, true, alpha)
    destruct(hand)
    var effect = MatrixStack.World.pushIdentity()
    let mat = effect.deref()
    let view = MatrixStack.View.top()
    mat.m[12] = -view.m[12]
    mat.m[13] = -view.m[13]
    mat.m[14] = -view.m[14]
    self.fullScreenEffectRenderer.render(renderer, LocalPlayer(target), alpha)
    destruct(effect)
  if self.client.isVRClient() and self.client.isRealityFullVRMode():
    var saved = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
    let constants = MceGlobalConstantBuffers.instance.worldConstantsHolographic
    constants.getMatrixPatch(saved)
    constants.setMatrixPatch(self.client.getHoloInput().getTransform(TransformSpace(0x14), TransformSpace(0xf), TransformSpace(0)))
    var world = MatrixStack.World.push()
    var mat = world.deref()
    for i in 0 .. 3:
      mat.m[i] = mat.m[i] * 0.225'f32
      mat.m[4 + i] = mat.m[4 + i] * 0.25'f32
      mat.m[8 + i] = mat.m[8 + i] * 0.25'f32
    mat = world.deref()
    for i in 0 .. 3:
      mat.m[12 + i] = mat.m[4 + i] * -0.2'f32 + mat.m[12 + i] + mat.m[8 + i] * 0.22'f32
    self.fullScreenEffectRenderer.renderHeadlocked(target, alpha)
    constants.setMatrixPatch(saved)
    destruct(world)
  else:
    var world = MatrixStack.World.push(MatrixStack.View.top()[])
    let mat = world.deref()
    mat[] = GlobalScope.glmInverse(mat[])
    self.fullScreenEffectRenderer.renderHeadlocked(target, alpha)
    destruct(world)

proc renderItemInHand(self: InGamePlayScreen, player: Player, a1: bool, alpha: float32) {.impl: "ingameplayscreen_renderItemInHand".} =
  var proj = MatrixStack.Projection.push()
  let fov = self.client.getLevelRenderer().getLevelRendererPlayer().getFov(alpha, false)
  let width = self.client.getScreenWidth()
  let height = self.client.getScreenHeight()
  let zFar = self.client.getLevelRenderer().getLevelRendererPlayer().getRenderDistance()
  let aspect = float32(width) / float32(height)
  let zNear = LevelRenderer.Z_NEAR
  let slope = tan(fov * 0.008726646'f32)
  let depth = 1.0'f32 / (zFar - zNear)
  var perspective: Matrix
  perspective.m[0] = 1.0'f32 / (aspect * slope)
  perspective.m[5] = 1.0'f32 / slope
  perspective.m[10] = -(zNear + zFar) * depth
  perspective.m[11] = -1.0
  perspective.m[14] = zNear * -2.0'f32 * zFar * depth
  proj.assign(perspective)
  var world = MatrixStack.World.push()
  if self.client.getOptions().getBobView():
    self.client.getLevelRenderer().getLevelRendererPlayer().bobView(`*`(world)[], alpha)
    let rot = player.getInterpolatedRotation(alpha)
    let now = getTimeS()
    let elapsed = float32(now - self.lastHandTime)
    self.lastHandTime = now
    let step = if -1.1920929e-07'f32 < elapsed: minss(elapsed, 0.2'f32) else: 0.2'f32
    let turnX = rot.x - self.lastRot.x
    let turnY = rot.y - self.lastRot.y
    let rate = 1.0'f32 / step
    var targetX = self.handRotTarget.x * 0.8'f32 + 0.2'f32 * rate * turnX
    var targetY = 0.8'f32 * self.handRotTarget.y + turnY * 0.2'f32 * rate
    targetX = maxss(minss(targetX, 50.0'f32), -50.0'f32)
    targetY = maxss(minss(targetY, 50.0'f32), -50.0'f32)
    self.handRotTarget = Vec2(x: targetX, y: targetY)
    var velX = self.handRotVel.x
    if step > 0:
      let pullX = targetX * 90.0'f32
      let pullY = targetY * 90.0'f32
      var velY = self.handRotVel.y
      var posX = self.handRot.x
      var posY = self.handRot.y
      var remaining = step
      while true:
        let h = minss(remaining, 0.008333334'f32)
        velX = (velX * -42.0'f32 + pullX - posX * 900.0'f32) * h + velX
        velY = (velY * -42.0'f32 + pullY - posY * 900.0'f32) * h + velY
        posX = velX * h + posX
        remaining = remaining - h
        posY = h * velY + posY
        if not (remaining > 0):
          break
      self.handRotVel = Vec2(x: velX, y: velY)
      self.handRot = Vec2(x: posX, y: posY)
    if absf(velX) >= 1000.0'f32 or absf(self.handRotVel.y) >= 1000.0'f32:
      self.handRotVel = Vec2(x: 0, y: 0)
    glmRotate(world.deref()[], self.handRot.x, 1.0, 0.0, 0.0)
    glmRotate(world.deref()[], self.handRot.y, 0.0, 1.0, 0.0)
    self.lastRot = rot
  if not player.isSleeping():
    if not self.client.getOptions().getHideGui():
      EntityRenderDispatcher.getInstance().getItemInHandRenderer().render(a1, alpha)
  destruct(world)
  destruct(proj)

proc shouldClipLiquids(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_shouldClipLiquids".} =
  let player = self.client.getLocalPlayer()
  if player == nil:
    return false
  let item = player.getSelectedItem()
  if not item.valid or item.item == nil or item[].isNull():
    return false
  if player.isUnderLiquid(MaterialType(0x25)):
    return false
  player.getSelectedItem()[].isLiquidClipItem()

proc getThirdPersonSetting(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_getThirdPersonSetting".} =
  self.client.getOptions().getPlayerViewPerspective() != 0

proc isHoloViewer(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_isHoloViewer".} =
  false

proc getScreenName(self: InGamePlayScreen): string {.impl: "ingameplayscreen_getScreenName".} =
  "in_game_play_screen"

proc getScreenNameW(self: InGamePlayScreen): seq[uint32] {.impl: "ingameplayscreen_getScreenNameW".} =
  for c in "in_game_play_screen":
    result.add uint32(c)

proc setCorrectViewProj(self: InGamePlayScreen, constants: MceWorldConstantsHolographic) {.impl: "ingameplayscreen_setCorrectViewProj".} =
  if (self.client.getHoloInput().holographicMode() and 0xff) != 0:
    ScreenSetupCleanupHelper.setupForVRDrawing(self.client, constants)

proc getSendEvents(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_getSendEvents".} =
  true

proc isPlayScreen(self: InGamePlayScreen): bool {.impl: "ingameplayscreen_isPlayScreen".} =
  true
