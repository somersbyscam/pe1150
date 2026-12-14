import gamemath
import api

proc construct(self: HolographicPlatform) {.impl: "holographicplatform_construct".} =
  self.stereoEnabled = true
  self.vrLayeringActive = false
  self.allowMirrorPresent = true
  self.holoUITimeout = 0
  self.featureFlags = 0xc00
  self.stickCursorActive = false
  self.unk2d2 = false

  self.frameData.unk0 = Vec3(x: 0, y: 0, z: 0)
  self.frameData.unk28 = Matrix.IDENTITY
  self.frameData.unk6c = Matrix.IDENTITY
  self.frameData.unkac = Matrix.IDENTITY
  self.frameData.unkec = Matrix.IDENTITY
  self.frameData.unk130 = Matrix.IDENTITY
  self.frameData.unk170 = Matrix.IDENTITY
  self.frameData.unk1b4 = Matrix.IDENTITY
  self.unk210 = 0x4000
  self.transforms.clear()
  self.cursorWorldParams = @[]
  self.newFrameOfReferencePending = false
  self.unk240 = Matrix.IDENTITY
  self.unk280 = Vec3(x: 1, y: 1, z: 1)
  self.unk290 = 0
  self.unk294 = 0
  self.unk298 = ""
  self.unk2ac = 1'f32
  self.unk2b4 = 0
  self.unk2b8 = 1'f32
  self.unk2bc = 0.6499999761581421'f32
  self.unk2c0 = -1'f32
  self.unk2c4 = -1'f32
  self.gazeCursor = Vec2(x: -1, y: -1)
  self.unk2d0 = false
  self.unk2d1 = false
  self.hmdPositionSpring = Vec3.ZERO
  self.unk2a0 = Vec3.ZERO

proc getSoundSystemOutputDevice(self: HolographicPlatform, guid: var SoundSystemGUID) {.impl: "holographicplatform_getSoundSystemOutputDevice".} =
  guid = default(SoundSystemGUID)

proc setNewFrameOfReferenceFrameData(self: HolographicPlatform, data: HolographicPlatformHoloFrameOfReferenceSetupData) {.impl: "holographicplatform_setNewFrameOfReferenceFrameData".} =
  threadMutexLock(addr self.unk210)
  self.frameData.assign(data)
  self.transforms.clear()
  self.prepPlatformSpecificTransforms()
  self.handleSituationalTransforms()
  self.newFrameOfReferencePending = true
  threadMutexUnlock(addr self.unk210)

proc assign(self: var HolographicPlatformHoloFrameOfReferenceSetupData, other: HolographicPlatformHoloFrameOfReferenceSetupData) {.impl: "holographicplatform_assign".} =
  self.unk0 = other.unk0
  self.unkc = other.unkc
  self.unk10 = other.unk10
  self.unk14 = other.unk14
  self.unk18 = other.unk18
  self.unk1c = other.unk1c
  self.unk20 = other.unk20
  self.unk24 = other.unk24
  self.unk28 = other.unk28
  self.unk68 = other.unk68
  self.unk6c = other.unk6c
  self.unkac = other.unkac
  self.unkec = other.unkec
  self.unk12c = other.unk12c
  self.unk130 = other.unk130
  self.unk170 = other.unk170
  self.situation = other.situation
  self.unk1b4 = other.unk1b4

proc handleSituationalTransforms(self: HolographicPlatform) {.impl: "holographicplatform_handleSituationalTransforms".} =
  var transform: Matrix
  case self.frameData.situation
  of 1, 2:
    transform = self.getTransform(TransformSpace(7), TransformSpace(0xf))
  of 3:
    transform = self.frameData.unk1b4
  of 4:
    transform = self.getTransform(TransformSpace(9), TransformSpace(0xf))
  of 5:
    transform = self.frameData.unk130
  of 6:
    transform = self.getTransform(TransformSpace(0x11), TransformSpace(0xf))
  else:
    transform = Matrix.IDENTITY
  self.insertIntoMap(TransformSpace(8), TransformSpace(0xf), transform)

proc getTransform(self: HolographicPlatform, a: TransformSpace, b: TransformSpace, c: TransformSpace): Matrix {.impl: "holographicplatform_getTransform".} =
  if int32(c) == 0:
    return self.getTransform(a, b)
  let first = self.getTransform(a, c)
  let second = self.getTransform(c, b)
  glmMul(second, first)

proc insertIntoMap(self: HolographicPlatform, fromSpace: TransformSpace, toSpace: TransformSpace, transform: var Matrix) {.impl: "holographicplatform_insertIntoMap".} =
  let key = int32(toSpace) * 0x10000 + int32(fromSpace)
  if key notin self.transforms:
    self.transforms[key] = transform
  template m(i: int): float32 = transform.m[i]
  let
    c1 = m(15) * m(10) - m(11) * m(14)
    c2 = m(9) * m(15) - m(13) * m(11)
    c3 = m(9) * m(14) - m(13) * m(10)
    c4 = m(15) * m(8) - m(11) * m(12)
    c5 = m(14) * m(8) - m(10) * m(12)
    c6 = m(8) * m(13) - m(12) * m(9)
  let determinant = m(3) * ((c5 * m(5) - m(6) * c6) - c3 * m(4)) +
    m(1) * ((m(6) * c4 - m(7) * c5) - c1 * m(4)) +
    (m(7) * c3 + (m(5) * c1 - m(6) * c2)) * m(0) +
    m(2) * ((m(7) * c6 - c4 * m(5)) + c2 * m(4))
  if abs(determinant) >= 1.1920929e-07'f32:
    let reverseKey = int32(fromSpace) * 0x10000 + int32(toSpace)
    if reverseKey notin self.transforms:
      self.transforms[reverseKey] = GlobalScope.glmInverse(transform)

proc addToHMDPositionSpring(self: HolographicPlatform, delta: Vec3) {.impl: "holographicplatform_addToHMDPositionSpring".} =
  self.hmdPositionSpring.x = self.hmdPositionSpring.x + delta.x
  self.hmdPositionSpring.y = self.hmdPositionSpring.y + delta.y
  self.hmdPositionSpring.z = self.hmdPositionSpring.z + delta.z

proc removeFromHMDPositionSpring(self: HolographicPlatform, delta: Vec3) {.impl: "holographicplatform_removeFromHMDPositionSpring".} =
  let spring = self.hmdPositionSpring
  let squared = spring.z * spring.z + spring.x * spring.x + spring.y * spring.y
  if not (squared > 0.001'f32):
    return
  var direction = delta
  let length = sqrt(direction.z * direction.z + direction.x * direction.x + direction.y * direction.y)
  if length >= 0.0001'f32:
    let inv = 1'f32 / length
    direction = Vec3(x: direction.x * inv, y: direction.y * inv, z: direction.z * inv)
  else:
    direction = Vec3.ZERO
  let springLength = sqrt(squared)
  var normal: Vec3
  if springLength >= 0.0001'f32:
    let inv = 1'f32 / springLength
    normal = Vec3(x: spring.x * inv, y: spring.y * inv, z: inv * spring.z)
  else:
    normal = Vec3.ZERO
  let dot = normal.z * direction.z + normal.x * direction.x + normal.y * direction.y
  if not (dot >= 0'f32):
    var factor = minss((length / springLength) * abs(dot), 1'f32)
    factor = 1'f32 - factor
    self.hmdPositionSpring = Vec3(x: spring.x * factor, y: spring.y * factor, z: spring.z * factor)

proc getTransform(self: HolographicPlatform, fromSpace: TransformSpace, toSpace: TransformSpace): Matrix {.impl: "holographicplatform_getTransformV2".} =
  if self.newFrameOfReferencePending and int32(fromSpace) != int32(toSpace):
    threadMutexLock(addr self.unk210)
    let key = int32(toSpace) * 0x10000 + int32(fromSpace)
    if key in self.transforms:
      let found = self.transforms.getOrDefault(key)
      threadMutexUnlock(addr self.unk210)
      return found
    self.makeTransform(fromSpace, toSpace)
    if key in self.transforms:
      let found = self.transforms.getOrDefault(key)
      threadMutexUnlock(addr self.unk210)
      return found
    self.makeTransform(toSpace, fromSpace)
    if key in self.transforms:
      let found = self.transforms.getOrDefault(key)
      threadMutexUnlock(addr self.unk210)
      return found
    threadMutexUnlock(addr self.unk210)
  Matrix.IDENTITY

proc getRotation(self: HolographicPlatform, a: TransformSpace, b: TransformSpace, c: TransformSpace): Matrix {.impl: "holographicplatform_getRotation".} =
  result = self.getTransform(a, b, c)
  result.m[12] = 0'f32
  result.m[13] = 0'f32
  result.m[14] = 0'f32
  result.m[15] = 1'f32

proc computeSpaceHash(self: HolographicPlatform, fromSpace: TransformSpace, toSpace: TransformSpace): int32 {.impl: "holographicplatform_computeSpaceHash".} =
  int32(toSpace) * 0x10000 + int32(fromSpace)

proc scaledColumns(source: Matrix, x: float32, y: float32): Matrix =
  result = source
  for row in 0 ..< 4:
    result.m[row] = x * source.m[row]
    result.m[4 + row] = y * source.m[4 + row]

proc makeTransform(self: HolographicPlatform, fromSpace: TransformSpace, toSpace: TransformSpace) {.impl: "holographicplatform_makeTransform".} =
  const bridges = [(5, 8, 6), (5, 9, 6), (5, 0xf, 8), (0x10, 0xe, 0xf), (0x13, 0xe, 0xf), (0xe, 1, 2), (7, 1, 2),
    (0x10, 7, 0xf), (0x13, 7, 0xf), (0x10, 8, 0xf), (0x13, 8, 0xf), (0x15, 0xe, 0xf), (0x16, 0xe, 0xf)]
  const lateBridges = [(0xe, 7, 0xf), (0xf, 10, 7), (0x10, 10, 0xf), (0x13, 10, 0xf), (10, 1, 2), (0x10, 9, 0xf),
    (0x13, 9, 0xf)]
  let src = int32(fromSpace)
  let dst = int32(toSpace)
  let identity = Matrix.IDENTITY
  var transform: Matrix
  if src == 2 and dst == 1:
    transform = identity
    transform.m[12] = self.frameData.unk0.x
    transform.m[13] = self.frameData.unk0.y
    transform.m[14] = self.frameData.unk0.z
  elif src == 2 and dst == 0xb:
    transform = identity
  elif src == 10 and dst == 7:
    transform = self.frameData.unk6c
  elif src == 2 and dst == 0xe:
    transform = self.frameData.unk28
  elif src == 2 and dst == 7:
    transform = self.frameData.unk28
  elif src == 5 and dst == 6:
    let scaleX = 2'f32 / (self.frameData.unkc * self.frameData.unk14)
    let scaleY = 2'f32 / (self.frameData.unk14 * self.frameData.unk10)
    var scale = scaledColumns(identity, scaleX, scaleY)
    var translate = identity
    for row in 0 ..< 4:
      scale.m[8 + row] = 0'f32
      translate.m[12 + row] = (-identity.m[row] - identity.m[4 + row]) + identity.m[12 + row]
    transform = glmMul(translate, scale)
  elif src == 6 and dst == 5:
    let scaleX = self.frameData.unkc * 0.5'f32 * self.frameData.unk14
    let scaleY = 0.5'f32 * self.frameData.unk10 * self.frameData.unk14
    var scale = scaledColumns(identity, scaleX, scaleY)
    var translate = identity
    for row in 0 ..< 4:
      scale.m[8 + row] = 0'f32
      translate.m[12 + row] = identity.m[row] + identity.m[12 + row] + identity.m[4 + row]
    transform = glmMul(scale, translate)
  elif src == 6 and dst == 8:
    if self.frameData.situation == 6:
      transform = self.frameData.unk170
    elif self.frameData.situation == 4:
      transform = scaledColumns(self.unk240, self.frameData.unk20 * 0.5'f32, self.frameData.unk24 * -0.5'f32)
    else:
      transform = scaledColumns(identity, self.frameData.unk20 * 0.5'f32, self.frameData.unk24 * -0.5'f32)
  elif src == 2 and dst == 10:
    let first = self.getTransform(TransformSpace(2), TransformSpace(7))
    let factor = self.frameData.unk68
    var scale = identity
    for i in 0 ..< 12:
      scale.m[i] = identity.m[i] * factor
    transform = glmMul(scale, first)
  elif src == 3 and dst == 2:
    transform = self.frameData.unkac
  elif src == 4 and dst == 3:
    transform = self.frameData.unkec
  else:
    var middle = -1'i32
    for bridge in bridges:
      if src == bridge[0] and dst == bridge[1]:
        middle = int32(bridge[2])
        break
    if middle < 0:
      for bridge in lateBridges:
        if src == bridge[0] and dst == bridge[1]:
          middle = int32(bridge[2])
          break
    if middle >= 0:
      let first = self.getTransform(fromSpace, TransformSpace(middle))
      let second = self.getTransform(TransformSpace(middle), toSpace)
      transform = glmMul(second, first)
    elif src == 0x13 and dst == 0xf:
      var aim = 0x10'i32
      if self.unk290 == 2:
        if (self.unk294 and 0xff00'i16) != 0:
          aim = 0x12
      elif self.unk290 == 1 and (self.unk294 and 0x00ff'i16) != 0:
        aim = 0x11
      transform = self.getTransform(TransformSpace(aim), TransformSpace(0xf))
    else:
      return
  self.insertIntoMap(fromSpace, toSpace, transform)

proc getAimToPoseMatrix(self: HolographicPlatform): Matrix {.impl: "holographicplatform_getAimToPoseMatrix".} =
  if self.unk290 == 2 and (self.unk294 and 0xff00'i16) != 0:
    return self.getTransform(TransformSpace(0x12), TransformSpace(0xf))
  if self.unk290 == 1 and (self.unk294 and 0x00ff'i16) != 0:
    return self.getTransform(TransformSpace(0x11), TransformSpace(0xf))
  self.getTransform(TransformSpace(0x10), TransformSpace(0xf))

proc getTransformTranslation(self: HolographicPlatform, a: TransformSpace, b: TransformSpace, c: TransformSpace): Vec3 {.impl: "holographicplatform_getTransformTranslation".} =
  let transform = self.getTransform(a, b, c)
  Vec3(x: transform.m[12], y: transform.m[13], z: transform.m[14])

proc getTransformXDir(self: HolographicPlatform, a: TransformSpace, b: TransformSpace, c: TransformSpace): Vec3 {.impl: "holographicplatform_getTransformXDir".} =
  let transform = self.getTransform(a, b, c)
  Vec3(x: transform.m[0], y: transform.m[1], z: transform.m[2])

proc getTransformYDir(self: HolographicPlatform, a: TransformSpace, b: TransformSpace, c: TransformSpace): Vec3 {.impl: "holographicplatform_getTransformYDir".} =
  let transform = self.getTransform(a, b, c)
  Vec3(x: transform.m[4], y: transform.m[5], z: transform.m[6])

proc getTransformZDir(self: HolographicPlatform, a: TransformSpace, b: TransformSpace, c: TransformSpace): Vec3 {.impl: "holographicplatform_getTransformZDir".} =
  let transform = self.getTransform(a, b, c)
  Vec3(x: transform.m[8], y: transform.m[9], z: transform.m[10])

proc insertTransformBridgeIntoMap(self: HolographicPlatform, a: TransformSpace, b: TransformSpace, c: TransformSpace) {.impl: "holographicplatform_insertTransformBridgeIntoMap".} =
  let first = self.getTransform(a, c)
  let second = self.getTransform(c, b)
  var combined = glmMul(second, first)
  self.insertIntoMap(a, b, combined)

proc prepPlatformSpecificTransforms(self: HolographicPlatform) {.impl: "holographicplatform_prepPlatformSpecificTransforms".} =
  const pairs = [(0xb, 0xf), (0xe, 0xf), (7, 0xf), (7, 0xe), (0xd, 0xf), (0x10, 0xf), (9, 0xf), (0x14, 0xf), (0xf, 0x15),
    (0x15, 0x17), (0xf, 0x16), (0x16, 0x18), (0x19, 0xf), (0x19, 0xf), (0x11, 0xf), (0x12, 0xf)]
  for pair in pairs:
    var identity = Matrix.IDENTITY
    self.insertIntoMap(TransformSpace(pair[0]), TransformSpace(pair[1]), identity)

proc setHeadlockedUITransform(self: HolographicPlatform, transform: Matrix) {.impl: "holographicplatform_setHeadlockedUITransform".} =
  self.unk240 = transform

proc isFeatureEnabled(self: HolographicPlatform, feature: uint32): bool {.impl: "holographicplatform_isFeatureEnabled".} =
  (self.featureFlags and feature) == feature

proc present(self: HolographicPlatform): bool {.impl: "holographicplatform_present".} =
  false

proc setVRLayeringActive(self: HolographicPlatform, active: bool) {.impl: "holographicplatform_setVRLayeringActive".} =
  self.vrLayeringActive = active

proc getVRLayeringActive(self: HolographicPlatform): bool {.impl: "holographicplatform_getVRLayeringActive".} =
  self.vrLayeringActive

proc getAllowMirrorPresent(self: HolographicPlatform): bool {.impl: "holographicplatform_getAllowMirrorPresent".} =
  self.allowMirrorPresent

proc processHoloUITimeout(self: HolographicPlatform): bool {.impl: "holographicplatform_processHoloUITimeout".} =
  let t = self.holoUITimeout
  if t < 1:
    return false
  self.holoUITimeout = if t < 2: 0 else: t - 1
  t < 2

proc destruct(self: HolographicPlatform) {.impl: "holographicplatform_destruct".} =
  self.unk298 = ""
  self.transforms.clear()

proc init(self: HolographicPlatform, options: Options) {.impl: "holographicplatform_init".} =
  discard

proc update(self: HolographicPlatform, client: ClientInstance) {.impl: "holographicplatform_update".} =
  discard

proc onAppFocusLost(self: HolographicPlatform) {.impl: "holographicplatform_onAppFocusLost".} =
  discard

proc onAppFocusGained(self: HolographicPlatform) {.impl: "holographicplatform_onAppFocusGained".} =
  discard

proc onAppSuspended(self: HolographicPlatform) {.impl: "holographicplatform_onAppSuspended".} =
  discard

proc onAppResumed(self: HolographicPlatform) {.impl: "holographicplatform_onAppResumed".} =
  discard

proc onHMDFocusGained(self: HolographicPlatform) {.impl: "holographicplatform_onHMDFocusGained".} =
  discard

proc onHMDFocusLost(self: HolographicPlatform) {.impl: "holographicplatform_onHMDFocusLost".} =
  discard

proc holographicMode(self: HolographicPlatform): int32 {.impl: "holographicplatform_holographicMode".} =
  0

proc getWorkerFramerate(self: HolographicPlatform): int32 {.impl: "holographicplatform_getWorkerFramerate".} =
  60

proc allowVRFrameExperience(self: HolographicPlatform): bool {.impl: "holographicplatform_allowVRFrameExperience".} =
  false

proc pauseIsDesired(self: HolographicPlatform): bool {.impl: "holographicplatform_pauseIsDesired".} =
  false

proc allowThirdPersonView(self: HolographicPlatform): bool {.impl: "holographicplatform_allowThirdPersonView".} =
  true

proc useSinglePassStereo(self: HolographicPlatform): bool {.impl: "holographicplatform_useSinglePassStereo".} =
  true

proc drawCubemapInMono(self: HolographicPlatform): bool {.impl: "holographicplatform_drawCubemapInMono".} =
  false

proc isVRMode(self: HolographicPlatform): bool {.impl: "holographicplatform_isVRMode".} =
  false

proc isARMode(self: HolographicPlatform): bool {.impl: "holographicplatform_isARMode".} =
  false

proc deviceHasPositionalTracking(self: HolographicPlatform): bool {.impl: "holographicplatform_deviceHasPositionalTracking".} =
  false

proc deviceNeedsToBeRemovedForXblSignin(self: HolographicPlatform): bool {.impl: "holographicplatform_deviceNeedsToBeRemovedForXblSignin".} =
  false

proc deviceNeedsToBeRemovedForSkinPicker(self: HolographicPlatform): bool {.impl: "holographicplatform_deviceNeedsToBeRemovedForSkinPicker".} =
  false

proc deviceNeedsToBeRemovedForFilePicker(self: HolographicPlatform): bool {.impl: "holographicplatform_deviceNeedsToBeRemovedForFilePicker".} =
  false

proc setUndockHandler(self: HolographicPlatform, handler: proc () {.closure, raises: [].}) {.impl: "holographicplatform_setUndockHandler".} =
  discard

proc numRequiredControllers(self: HolographicPlatform): int32 {.impl: "holographicplatform_numRequiredControllers".} =
  1

proc forceControllerUsage(self: HolographicPlatform): bool {.impl: "holographicplatform_forceControllerUsage".} =
  false

proc separateEyePasses(self: HolographicPlatform): bool {.impl: "holographicplatform_separateEyePasses".} =
  true

proc createRenderGraph(self: HolographicPlatform, graph: var MceRenderGraph, client: ClientInstance) {.impl: "holographicplatform_createRenderGraph".} =
  discard

proc isGazeDevicePresent(self: HolographicPlatform): bool {.impl: "holographicplatform_isGazeDevicePresent".} =
  false

proc isGestureDevicePresent(self: HolographicPlatform): bool {.impl: "holographicplatform_isGestureDevicePresent".} =
  false

proc useAlternateTouchInput(self: HolographicPlatform): bool {.impl: "holographicplatform_useAlternateTouchInput".} =
  false

proc resetBaseFrameOfReference(self: HolographicPlatform, a0: float32, a1: bool) {.impl: "holographicplatform_resetBaseFrameOfReference".} =
  discard

proc isLocated(self: HolographicPlatform): bool {.impl: "holographicplatform_isLocated".} =
  false

proc isPrimaryHandHeld(self: HolographicPlatform): bool {.impl: "holographicplatform_isPrimaryHandHeld".} =
  false

proc isSecondaryHandHeld(self: HolographicPlatform): bool {.impl: "holographicplatform_isSecondaryHandHeld".} =
  false

proc setScreenLocation(self: HolographicPlatform, position: Vec3, direction: ptr Vec3, distance: float32) {.impl: "holographicplatform_setScreenLocation".} =
  discard

proc setScreenLocation(self: HolographicPlatform, transform: Matrix) {.impl: "holographicplatform_setScreenLocationV2".} =
  discard

proc setScreenLocationOffset(self: HolographicPlatform, offset: Vec3) {.impl: "holographicplatform_setScreenLocationOffset".} =
  discard

proc resetScreenLocationOffset(self: HolographicPlatform) {.impl: "holographicplatform_resetScreenLocationOffset".} =
  discard

proc setHoloviewerLocation(self: HolographicPlatform, position: Vec3, direction: ptr Vec3, distance: float32, a3: bool) {.impl: "holographicplatform_setHoloviewerLocation".} =
  discard

proc setHoloviewerLocation(self: HolographicPlatform, transform: Matrix) {.impl: "holographicplatform_setHoloviewerLocationV2".} =
  discard

proc setRealityAnchorLocation(self: HolographicPlatform, transform: Matrix) {.impl: "holographicplatform_setRealityAnchorLocation".} =
  discard

proc getViewableScreenSize(self: HolographicPlatform, distance: float32): float32 {.impl: "holographicplatform_getViewableScreenSize".} =
  0

proc defaultLSRPlane(self: HolographicPlatform, location: HolographicPlatformMCLocation) {.impl: "holographicplatform_defaultLSRPlane".} =
  discard

proc updateLSRPlane(self: HolographicPlatform, location: HolographicPlatformMCLocation, position: Vec3) {.impl: "holographicplatform_updateLSRPlane".} =
  discard

proc getLastLSRPlanePosAndNormPS(self: HolographicPlatform, position: var Vec3, normal: var Vec3) {.impl: "holographicplatform_getLastLSRPlanePosAndNormPS".} =
  discard

proc getSRCastDistance(self: HolographicPlatform): float32 {.impl: "holographicplatform_getSRCastDistance".} =
  0

proc startEnvironmentScanning(self: HolographicPlatform): bool {.impl: "holographicplatform_startEnvironmentScanning".} =
  false

proc stopEnvironmentScanning(self: HolographicPlatform) {.impl: "holographicplatform_stopEnvironmentScanning".} =
  discard

proc resetEnvironmentScan(self: HolographicPlatform) {.impl: "holographicplatform_resetEnvironmentScan".} =
  discard

proc renderSRData(self: HolographicPlatform, a0: float32, a1: float32) {.impl: "holographicplatform_renderSRData".} =
  discard

proc getGazeCastResultPS(self: HolographicPlatform, a0: var Vec3, a1: var Vec3, a2: var Vec3): bool {.impl: "holographicplatform_getGazeCastResultPS".} =
  false

proc getStereoEnabled(self: HolographicPlatform): bool {.impl: "holographicplatform_getStereoEnabled".} =
  self.stereoEnabled

proc setStereoEnabled(self: HolographicPlatform, enabled: bool) {.impl: "holographicplatform_setStereoEnabled".} =
  self.stereoEnabled = enabled

proc delayForNextFingerPress(self: HolographicPlatform, ticks: int32) {.impl: "holographicplatform_delayForNextFingerPress".} =
  discard

proc getPreferredUIAspectRatio(self: HolographicPlatform): float32 {.impl: "holographicplatform_getPreferredUIAspectRatio".} =
  1.7777777910232544'f32

proc getPreferredLivingRoomLevelAspectRation(self: HolographicPlatform): float32 {.impl: "holographicplatform_getPreferredLivingRoomLevelAspectRation".} =
  1.7777777910232544'f32

proc getVRFOV(self: HolographicPlatform): float32 {.impl: "holographicplatform_getVRFOV".} =
  90

proc getDefaultIngameUIDistance(self: HolographicPlatform): float32 {.impl: "holographicplatform_getDefaultIngameUIDistance".} =
  1

proc getUIScreenWidthHeightScale(self: HolographicPlatform, width: var uint32, height: var uint32, scale: var float32) {.impl: "holographicplatform_getUIScreenWidthHeightScale".} =
  scale = 0'f32
  width = 0
  height = 0

proc getLivingRoomLevelTextureWidthHeight(self: HolographicPlatform, width: var uint32, height: var uint32, scale: var float32) {.impl: "holographicplatform_getLivingRoomLevelTextureWidthHeight".} =
  width = 0
  height = 0
  scale = 0

proc getItemInHandOffset(self: HolographicPlatform, offset: var Vec3) {.impl: "holographicplatform_getItemInHandOffset".} =
  offset = default(Vec3)

proc getUIRenderMode(self: HolographicPlatform): int32 {.impl: "holographicplatform_getUIRenderMode".} =
  0

proc getVRHUDRenderMode(self: HolographicPlatform): int32 {.impl: "holographicplatform_getVRHUDRenderMode".} =
  0

proc getVRLowFrequencyHUD(self: HolographicPlatform): bool {.impl: "holographicplatform_getVRLowFrequencyHUD".} =
  false

proc wantsToStealMouse(self: HolographicPlatform): bool {.impl: "holographicplatform_wantsToStealMouse".} =
  false

proc drawHolographicBordersForUI(self: HolographicPlatform): bool {.impl: "holographicplatform_drawHolographicBordersForUI".} =
  true

proc getDefaultHalfHoloScreenWidth(self: HolographicPlatform): float32 {.impl: "holographicplatform_getDefaultHalfHoloScreenWidth".} =
  0.35'f32

proc getAmbientBoost(self: HolographicPlatform, a0: float32): float32 {.impl: "holographicplatform_getAmbientBoost".} =
  0

proc clampToMinimumLight(self: HolographicPlatform): bool {.impl: "holographicplatform_clampToMinimumLight".} =
  true

proc setUIClipRect(self: HolographicPlatform, area: RectangleArea) {.impl: "holographicplatform_setUIClipRect".} =
  discard

proc getUIClipGrowPixels(self: HolographicPlatform): float32 {.impl: "holographicplatform_getUIClipGrowPixels".} =
  0

proc getMinimumLivingRoomFrameDistance(self: HolographicPlatform): float32 {.impl: "holographicplatform_getMinimumLivingRoomFrameDistance".} =
  0.1'f32

proc neverStealMouse(self: HolographicPlatform): bool {.impl: "holographicplatform_neverStealMouse".} =
  false

proc permitRendering(self: HolographicPlatform): bool {.impl: "holographicplatform_permitRendering".} =
  true

proc permitAudio(self: HolographicPlatform): bool {.impl: "holographicplatform_permitAudio".} =
  true
