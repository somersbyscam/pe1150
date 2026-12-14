import gamemath
import api

proc construct(self: var HoloHudDriftDynamics, client: ClientInstance) {.impl: "holohuddriftdynamics_construct".} =
  self.overlayPatch = Matrix.IDENTITY
  self.unk40 = Vec3(x: 0, y: 0, z: -1)
  self.unk4c = Vec3(x: 0, y: 0, z: 0)
  self.unk58 = Vec3(x: 0, y: 0, z: -1)
  self.unk64 = -1000
  self.unk68 = -1000
  self.unk6c = -1000
  self.lastTime = 0
  self.unk78 = true
  self.unk7c = 0.2
  self.unk80 = 0.1
  self.client = client

proc destruct(self: var HoloHudDriftDynamics) {.impl: "holohuddriftdynamics_destruct".} =
  discard

proc updateAndGenerateMatrixPatch(self: var HoloHudDriftDynamics): Matrix {.impl: "holohuddriftdynamics_updateAndGenerateMatrixPatch".} =
  self.generateOverlayPatch()
  self.overlayPatch

proc generateOverlayPatch(self: var HoloHudDriftDynamics) {.impl: "holohuddriftdynamics_generateOverlayPatch".} =
  self.updateDriftStateVector()
  let holo = self.client.getHoloInput()
  var width, height: uint32
  var uiScale: float32
  holo.getUIScreenWidthHeightScale(width, height, uiScale)
  let ratio = float32(float64(width)) / uiScale
  let scaleFactor = 0.0020000000949949026'f32 * ratio
  let yOffset = ratio * 0.0010000000474974513'f32 + -0.5'f32
  var drift = self.unk7c
  if not self.client.getOptions().getVRHudDrifts():
    drift = self.unk80
  let identity = Matrix.IDENTITY
  var scale = identity
  var rotation = identity
  var translation = identity
  let y = yOffset + drift
  for row in 0 ..< 4:
    scale.m[row] = identity.m[row] * scaleFactor
    scale.m[4 + row] = identity.m[4 + row] * scaleFactor
    scale.m[8 + row] = scaleFactor * identity.m[8 + row]

    rotation.m[row] = 8.742277657347586e-08'f32 * identity.m[8 + row] - identity.m[row]
    rotation.m[8 + row] = identity.m[row] * -8.742277657347586e-08'f32 - identity.m[8 + row]
    translation.m[12 + row] = (identity.m[8 + row] * 0.8500000238418579'f32 + y * identity.m[4 + row]) + identity.m[12 + row]
  let placed = glmMul(glmMul(translation, rotation), scale)
  if not self.client.getOptions().getVRHudDrifts():
    let uiToPose = holo.getTransform(TransformSpace(5), TransformSpace(8), TransformSpace(0))
    let aim = holo.getTransform(TransformSpace(0x10), TransformSpace(0xf), TransformSpace(0))
    if holo.getVRHUDRenderMode() == 0:
      self.overlayPatch = glmMul(glmMul(aim, placed), uiToPose)
    else:
      self.overlayPatch = glmMul(aim, placed)
    return
  let uiToPose = holo.getTransform(TransformSpace(5), TransformSpace(8), TransformSpace(0))
  var gaze = ScreenSetupCleanupHelper.computeGazeToHeadLockedRotation(self.client, self.unk40, 60'f32, 80'f32)
  var pos = holo.getTransformTranslation(TransformSpace(0x10), TransformSpace(0xf), TransformSpace(0))
  let oldX = self.unk64
  let oldY = self.unk68
  let oldZ = self.unk6c
  var dx = pos.x - oldX
  var dz = pos.z - oldZ
  var dy = pos.y - oldY
  let distance = sqrt((dz * dz + dx * dx) + dy * dy)
  if distance >= 1'f32:
    self.unk64 = pos.x
    self.unk68 = pos.y
    self.unk6c = pos.z
  elif not (distance > 0.1'f32):
    pos = Vec3(x: oldX, y: oldY, z: oldZ)
  else:
    if distance >= 9.999999747378752e-05'f32:
      let inv = 1'f32 / distance
      dx = dx * inv
      dy = dy * inv
      dz = dz * inv
    else:
      dx = Vec3.ZERO.x
      dy = Vec3.ZERO.y
      dz = Vec3.ZERO.z
    pos.x = (pos.x - dx * 0.1'f32) * 0.05'f32 + oldX * 0.949999988079071'f32
    pos.y = (pos.y - dy * 0.1'f32) * 0.05'f32 + oldY * 0.949999988079071'f32
    pos.z = (pos.z - dz * 0.1'f32) * 0.05'f32 + oldZ * 0.949999988079071'f32
    self.unk64 = pos.x
    self.unk68 = pos.y
    self.unk6c = pos.z
  gaze.m[12] = pos.x
  gaze.m[13] = pos.y
  gaze.m[14] = pos.z
  gaze.m[15] = 1'f32
  var lowered = identity
  for row in 0 ..< 4:
    lowered.m[12 + row] = identity.m[12 + row] - identity.m[4 + row] * 0.1'f32
  let anchored = glmMul(gaze, lowered)
  if holo.getVRHUDRenderMode() == 0:
    self.overlayPatch = glmMul(glmMul(anchored, placed), uiToPose)
  else:
    self.overlayPatch = glmMul(anchored, placed)

proc updateDriftStateVector(self: var HoloHudDriftDynamics) {.impl: "holohuddriftdynamics_updateDriftStateVector".} =
  let now = getTimeS()
  let elapsed = float32(now - self.lastTime)
  if not (elapsed >= 1.1920928955078125e-07'f32):
    return
  if 0.25'f32 < elapsed:
    self.lastTime = now
    return
  if not (sqrt(self.unk40.z * self.unk40.z + self.unk40.x * self.unk40.x + self.unk40.y * self.unk40.y) >= 0.5'f32):
    self.unk40 = Vec3(x: 0, y: 0, z: -1)
  if not (sqrt(self.unk58.z * self.unk58.z + self.unk58.x * self.unk58.x + self.unk58.y * self.unk58.y) >= 0.5'f32):
    self.unk58 = Vec3(x: 0, y: 0, z: -1)
  self.lastTime = now
  let epsilon = 1.1920928955078125e-07'f32
  let tiny = cast[float32](0x38d1b717'u32)
  let degrad = cast[float32](0x3c8efa35'u32)
  let raddeg = Math.RADDEG
  let holo = self.client.getHoloInput()
  let ahead = holo.getTransformZDir(TransformSpace(0x10), TransformSpace(0xf), TransformSpace(0))
  let flat = sqrt(ahead.z * ahead.z + ahead.x * ahead.x)
  var pitch = arctan2(-ahead.y, flat) * raddeg
  pitch = pitch - self.client.getGameRenderer().unk254
  let lift = if pitch > 0'f32: 0.5'f32 else: 1'f32
  pitch = self.client.getGameRenderer().unk260 * lift + pitch
  let bodyRot = self.client.getCameraTargetEntity().getInterpolatedRotation(1'f32)
  let identity = Matrix.IDENTITY
  let yawAngle = bodyRot.y * cast[float32](0xbc8efa35'u32)
  let c1 = cos(yawAngle)
  let s1 = sin(yawAngle)
  let negS1 = -s1
  var turn: Matrix
  var row2: array[4, float32]
  for i in 0 .. 3:
    turn.m[i] = negS1 * identity.m[8 + i] + identity.m[i] * c1
    row2[i] = c1 * identity.m[8 + i] + s1 * identity.m[i]
  pitch = pitch * degrad
  let c2 = cos(pitch)
  let s2 = sin(pitch)
  let negS2 = -s2
  for i in 0 .. 3:
    turn.m[4 + i] = s2 * row2[i] + identity.m[4 + i] * c2
    turn.m[8 + i] = c2 * row2[i] + negS2 * identity.m[4 + i]
    turn.m[12 + i] = identity.m[12 + i]
  let base = holo.getTransform(TransformSpace(2), TransformSpace(0xf), TransformSpace(0xe))
  let gaze = glmMul(base, turn)
  var vx = gaze.m[8]
  var vy = gaze.m[9]
  var vz = gaze.m[10]
  let gazeLength = sqrt((vz * vz + vx * vx) + vy * vy)
  if gazeLength >= tiny:
    let inv = 1'f32 / gazeLength
    vx = vx * inv
    vy = vy * inv
    vz = vz * inv
  else:
    vx = Vec3.ZERO.x
    vy = Vec3.ZERO.y
    vz = Vec3.ZERO.z
  if self.unk78:
    self.unk58 = Vec3(x: vx, y: vy, z: vz)
    self.unk78 = false
  let prev = self.unk58
  let crossX = prev.y * vz - prev.z * vy
  let crossY = prev.z * vx - prev.x * vz
  let crossZ = prev.x * vy - prev.y * vx
  var spinX = 0'f32
  var spinY = 0'f32
  var spinZ = 0'f32
  if sqrt((crossZ * crossZ + crossY * crossY) + crossX * crossX) > epsilon:
    let dx = vx - prev.x
    let dy = vy - prev.y
    let dz = vz - prev.z
    let moved = sqrt((dz * dz + dx * dx) + dy * dy)
    spinX = crossX * moved
    spinY = crossY * moved
    spinZ = crossZ * moved
  let u = self.unk40
  var torqueX = 0'f32
  var torqueY = 0'f32
  var torqueZ = 0'f32
  let yawOff = float32(arccos(float64(u.z) * float64(vz) + float64(u.x) * float64(vx))) * raddeg
  if yawOff > 3'f32:
    let gain = yawOff + -3'f32
    torqueY = (gain + gain) * (u.z * vx - u.x * vz)
  let flatGaze = sqrt(vz * vz + vx * vx)
  let flatHud = sqrt(u.z * u.z + u.x * u.x)
  let pitchOff = raddeg * float32(arccos(float64(u.y) * float64(vy) + float64(flatHud) * float64(flatGaze)))
  if pitchOff > 3'f32:
    var gain = pitchOff + -3'f32
    gain = gain + gain
    var axisX = vz * u.y - u.z * vy
    var axisY = 0'f32
    var axisZ = vy * u.x - vx * u.y
    let axisLength = sqrt(axisZ * axisZ + axisX * axisX)
    if axisLength >= tiny:
      let inv = 1'f32 / axisLength
      axisX = axisX * inv
      axisZ = axisZ * inv
    else:
      axisX = Vec3.ZERO.x
      axisY = Vec3.ZERO.y
      axisZ = Vec3.ZERO.z
    torqueX = axisX * gain
    torqueZ = axisZ * gain
    torqueY = torqueY + axisY * gain
  let w = self.unk4c
  let speed = sqrt((w.z * w.z + w.x * w.x) + w.y * w.y)
  if speed > cast[float32](0x3a83126f'u32):
    var dragX, dragY, dragZ: float32
    if speed >= tiny:
      let inv = 1'f32 / speed
      dragX = w.x * inv
      dragY = w.y * inv
      dragZ = inv * w.z
    else:
      dragX = Vec3.ZERO.x
      dragY = Vec3.ZERO.y
      dragZ = Vec3.ZERO.z
    torqueX = torqueX - dragX
    torqueY = torqueY - dragY
    torqueZ = torqueZ - dragZ
  let stiffness = cast[float32](0x4107c3b6'u32)
  var wx = ((spinX - w.x) * stiffness + torqueX) * elapsed + w.x
  var wy = ((spinY - w.y) * stiffness + torqueY) * elapsed + w.y
  var wz = ((spinZ - w.z) * stiffness + torqueZ) * elapsed + w.z
  let newSpeed = sqrt((wz * wz + wx * wx) + wy * wy)
  var unit = Math.DEGRAD
  if not (newSpeed >= cast[float32](0x3c23d70a'u32)):
    wx = 0'f32
    wy = 0'f32
    wz = 0'f32
  else:
    let limit = 200'f32 * unit
    if newSpeed > limit:
      if newSpeed >= tiny:
        let inv = 1'f32 / newSpeed
        wx = wx * inv
        wy = wy * inv
        wz = wz * inv
      else:
        wx = Vec3.ZERO.x
        wy = Vec3.ZERO.y
        wz = Vec3.ZERO.z
      wx = wx * limit
      wy = wy * limit
      wz = wz * limit
  self.unk4c = Vec3(x: wx, y: wy, z: wz)
  let turnSpeed = sqrt((wz * wz + wx * wx) + wy * wy)
  var ax, ay, az: float32
  if turnSpeed >= tiny:
    let inv = 1'f32 / turnSpeed
    ax = wx * inv
    ay = wy * inv
    az = wz * inv
  else:
    ax = Vec3.ZERO.x
    ay = Vec3.ZERO.y
    az = Vec3.ZERO.z
  if turnSpeed > epsilon:
    let angle = turnSpeed * degrad
    let c = cos(angle)
    let s = sin(angle)
    let inv = 1'f32 / sqrt((az * az + ax * ax) + ay * ay)
    ax = ax * inv
    ay = ay * inv
    az = inv * az
    let omc = 1'f32 - c
    let tx = ax * omc
    let ty = ay * omc
    let tz = omc * az
    let r00 = tx * ax + c
    let r01 = tx * ay + az * s
    let r02 = tx * az - ay * s
    let r10 = ty * ax - az * s
    let r11 = ty * ay + c
    let r12 = ty * az + s * ax
    let r20 = ax * tz + ay * s
    let r21 = ay * tz - s * ax
    let r22 = tz * az + c
    let i = identity.m
    let m0x = (r02 * i[8] + r00 * i[0]) + r01 * i[4]
    let m0y = (r02 * i[9] + r00 * i[1]) + r01 * i[5]
    let m0z = (r02 * i[10] + r00 * i[2]) + r01 * i[6]
    let m1x = (r12 * i[8] + r10 * i[0]) + r11 * i[4]
    let m1y = (r12 * i[9] + r10 * i[1]) + r11 * i[5]
    let m1z = (r12 * i[10] + r10 * i[2]) + r11 * i[6]
    let m2x = (i[8] * r22 + i[0] * r20) + i[4] * r21
    let m2y = (i[9] * r22 + i[1] * r20) + i[5] * r21
    let m2z = (r22 * i[10] + r20 * i[2]) + r21 * i[6]
    let nx = ((m1x * u.y + i[12]) + m2x * u.z) + m0x * u.x
    var ny = ((m1y * u.y + i[13]) + m2y * u.z) + m0y * u.x
    let nz = ((m1z * u.y + i[14]) + m2z * u.z) + m0z * u.x
    let flatSq = nz * nz + nx * nx
    let flatLength = sqrt(flatSq)
    let tilt = arctan2(ny, flatLength) * raddeg
    let tiltLimit = cast[float32](0x42b3cccd'u32)
    let tiltFloor = cast[float32](0xc2b3cccd'u32)
    if tilt > tiltLimit:
      ny = flatLength * tan(unit * tiltLimit)
    elif not (tilt >= tiltFloor):
      ny = flatLength * tan(unit * tiltFloor)
    let length = sqrt(flatSq + ny * ny)
    if length >= tiny:
      let scale = 1'f32 / length
      self.unk40 = Vec3(x: nx * scale, y: ny * scale, z: nz * scale)
    else:
      self.unk40 = Vec3.ZERO
  self.unk58 = Vec3(x: vx, y: vy, z: vz)

proc adjustGazeToPoseDelta(self: var HoloHudDriftDynamics, delta: Vec3): Vec3 {.impl: "holohuddriftdynamics_adjustGazeToPoseDelta".} =
  let dx = delta.x - self.unk64
  let dz = delta.z - self.unk6c
  let dy = delta.y - self.unk68
  var length = sqrt(dz * dz + dx * dx + dy * dy)
  if 1'f32 <= length:
    self.unk64 = delta.x
    self.unk68 = delta.y
    self.unk6c = delta.z
  elif 0.1'f32 < length:
    var normal: Vec3
    if 0.0001'f32 <= length:
      length = 1'f32 / length
      normal = Vec3(x: dx * length, y: dy * length, z: dz * length)
    else:
      normal = Vec3.ZERO
    let pullY = (delta.y - normal.y * 0.1'f32) * 0.05'f32
    let pullZ = (delta.z - normal.z * 0.1'f32) * 0.05'f32
    let keptY = self.unk68 * 0.95'f32
    let keptZ = self.unk6c * 0.95'f32
    self.unk64 = self.unk64 * 0.95'f32 + (delta.x - normal.x * 0.1'f32) * 0.05'f32
    self.unk68 = keptY + pullY
    self.unk6c = keptZ + pullZ
  Vec3(x: self.unk64, y: self.unk68, z: self.unk6c)
