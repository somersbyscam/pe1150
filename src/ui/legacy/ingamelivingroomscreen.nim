import gamemath
import api
import gfx/entity/gfxentitytypes

func hasNoHit(hit: HitResult): bool =
  (int32(ord(hit.kind)) and not 1'i32) == 2

proc construct(self: InGameLivingRoomScreen, game: MinecraftGame, client: ClientInstance) {.impl: "ingamelivingroomscreen_construct".} =
  construct(InGamePlayScreen(self), game, client)
  self.cursorDirection = Vec3(x: 1.0, y: 0, z: 1.0)
  self.cursorOrigin = Vec3(x: 0, y: 0, z: 0)
  self.savedWidth = 0
  self.savedHeight = 0
  self.savedGuiScale = 0
  self.savedUISize = false
  if not InGameLivingRoomScreen.hintShown:
    let cycles = self.client.getOptions().getVRLivingRoomHintTime()
    self.client.getHolosceneRenderer().resetLivingRoomHintText(self.client.getHoloInput().unk298, Color.WHITE, cycles)
    if cycles == 0x12:
      InGameLivingRoomScreen.hintShown = true

proc destruct(self: InGameLivingRoomScreen) {.impl: "ingamelivingroomscreen_destruct".} =
  InGamePlayScreen_destruct(self)

proc terminate(self: InGameLivingRoomScreen) {.impl: "ingamelivingroomscreen_terminate".} =
  Screen_terminate(self)
  self.client.getHolosceneRenderer().resetLivingRoomHintText(self.client.getHoloInput().unk298, Color.WHITE, 0)
  if self.savedUISize:
    self.client.setUISizeAndScale(self.savedWidth, self.savedHeight, self.savedGuiScale)

proc handleCommandEvent(self: InGameLivingRoomScreen, command: VoiceCommand) {.impl: "ingamelivingroomscreen_handleCommandEvent".} =
  discard

proc init(self: InGameLivingRoomScreen, width: int32, height: int32) {.impl: "ingamelivingroomscreen_init".} =
  InGamePlayScreen_init(self, width, height)
  var location = Matrix.IDENTITY
  for i in 0 .. 3:
    location.m[12 + i] = location.m[12 + i] - (location.m[8 + i] + location.m[8 + i])
  self.client.getHoloInput().setScreenLocation(location)
  if not InGameLivingRoomScreen.alignmentReset:
    self.client.getOptions().setResetPlayerAlignment(true)
    InGameLivingRoomScreen.alignmentReset = true
  if not self.savedUISize:
    self.savedWidth = self.minecraftGame.getScreenWidth()
    self.savedHeight = self.minecraftGame.getScreenHeight()
    self.savedGuiScale = GuiData.getGuiScale()
    self.savedUISize = true
  var textureWidth, textureHeight: uint32
  var scale: float32
  self.client.getHoloInput().getLivingRoomLevelTextureWidthHeight(textureWidth, textureHeight, scale)
  self.client.setUISizeAndScale(cast[int32](textureWidth), cast[int32](textureHeight), scale)

proc setHoloMode(self: InGameLivingRoomScreen) {.impl: "ingamelivingroomscreen_setHoloMode".} =
  self.client.setClientPlayMode(ClientPlayMode(6))

proc postLevelRender(self: InGameLivingRoomScreen, context: var ScreenContext) {.impl: "ingamelivingroomscreen_postLevelRender".} =
  discard

proc updateFreeformPickDirection(self: InGameLivingRoomScreen, alpha: float32, a1: var Vec3, a2: var Vec3): bool {.impl: "ingamelivingroomscreen_updateFreeformPickDirection".} =
  if self.client.isShowingMenu():
    return false
  let level = self.client.getGameRenderer().level
  if not self.client.getHoloInput().unk2d0:
    if not self.client.getOptions().getVRLivingRoomCursorCentered():
      level.getHitResult().kind = hrtNoHit
      return false
  var pointerX = self.client.getGameRenderer().unk108
  var pointerY = self.client.getGameRenderer().unk10c
  block aim:
    if self.client.getLocalPlayer().isUsingItem():
      if self.client.getLocalPlayer().getItemInUse().item == Item.mBow:
        pointerX = 0
        pointerY = 0
        break aim
    if self.client.getOptions().getVRLivingRoomCursorCentered():
      pointerX = 0
      pointerY = 0
  let screen = self.client.getHoloInput().getTransform(TransformSpace(6), TransformSpace(5), TransformSpace(0)).m
  let guiScale = GuiData.getGuiScale()
  let heightA = self.client.getScreenHeight()
  let width = self.client.getScreenWidth()
  let heightB = self.client.getScreenHeight()
  let proj = self.client.getHoloInput().getTransform(TransformSpace(4), TransformSpace(3), TransformSpace(0))
  let view = self.client.getHoloInput().getTransform(TransformSpace(3), TransformSpace(2), TransformSpace(0))
  let pos = self.client.getCameraTargetEntity().getInterpolatedPosition(alpha)
  let m = GlobalScope.glmInverse(glmMul(proj, view)).m
  let fx = ((screen[0] * pointerX + screen[12] + screen[4] * pointerY) * guiScale) / float32(width)
  let fy = (float32(heightA) - (pointerX * screen[1] + screen[13] + pointerY * screen[5]) * guiScale) / float32(heightB)
  let nx = fx + -1.0'f32 + fx
  let ny = -1.0'f32 + fy + fy
  let nearW = 1.0'f32 / (m[7] * ny + m[3] * nx - m[11] + m[15])
  let nearX = (m[4] * ny + m[0] * nx - m[8] + m[12]) * nearW + pos.x
  let nearY = (m[5] * ny + m[1] * nx - m[9] + m[13]) * nearW + pos.y
  let nearZ = nearW * (m[6] * ny + m[2] * nx - m[10] + m[14]) + pos.z
  let farW = 1.0'f32 / (nx * m[3] + m[11] + m[15] + ny * m[7])
  let farX = (m[0] * nx + m[8] + m[12] + m[4] * ny) * farW + pos.x
  let farY = (m[1] * nx + m[9] + m[13] + m[5] * ny) * farW + pos.y
  let farZ = farW * (m[2] * nx + m[10] + m[14] + m[6] * ny) + pos.z
  let perspective = self.client.getOptions().getPlayerViewPerspective()
  a1 = Vec3(x: nearX, y: nearY, z: nearZ)
  var dx = farX - nearX
  var dy = farY - nearY
  var dz = farZ - nearZ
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
  let region = self.client.getCameraTargetEntity().getRegion()
  let liquid = self.shouldClipLiquids()
  level.getHitResult() = region.clip(start, stop, liquid, false, 200, false)
  if perspective != 0 and not level.getHitResult().hasNoHit():
    if self.client.getCameraTargetEntity().distanceToSqr(level.getHitResult().pos) > 144.0'f32:
      level.getHitResult().kind = hrtNoHit
  self.cursorOrigin = a1
  self.cursorDirection = a2
  true

proc updateInGameCursor(self: InGameLivingRoomScreen) {.impl: "ingamelivingroomscreen_updateInGameCursor".} =
  if self.client.isShowingMenu():
    return
  if not self.client.getHoloInput().unk2d0:
    if not self.client.getOptions().getVRLivingRoomCursorCentered():
      return
  var params = HolographicPlatformHoloCursorWorldParams(
    hit: self.client.getCameraTargetEntity().getLevel().getHitResult(), unk78: 1.0, unk7c: 1.0)
  params.unk44 = self.getPickRange()
  params.unk48 = self.pickDirection
  params.unk54 = self.cursorOrigin
  params.unk60 = self.cursorDirection
  params.unk80 = true
  if self.client.getLocalPlayer().isUsingItem():
    if self.client.getLocalPlayer().getItemInUse().item == Item.mBow:
      params.unk82 = true
  self.client.getHoloInput().cursorWorldParams.add params

proc tick(self: InGameLivingRoomScreen, a0: int32, a1: int32) {.impl: "ingamelivingroomscreen_tick".} =
  if self.client.getRealityModeToggleTriggered():
    self.client.getOptions().setVRLivingRoomHintTime(0x12)
    self.client.getOptions().setPlayerViewPerspective(0)
    self.client.getScreenChooser().pushRealityModeTransitionScreen()
  InGamePlayScreen_tick(self, a0, a1)

proc getScreenName(self: InGameLivingRoomScreen): string {.impl: "ingamelivingroomscreen_getScreenName".} =
  "in_game_living_room_screen"

proc getScreenNameW(self: InGameLivingRoomScreen): seq[uint32] {.impl: "ingamelivingroomscreen_getScreenNameW".} =
  for c in "in_game_living_room_screen":
    result.add uint32(c)
