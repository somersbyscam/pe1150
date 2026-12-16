import api
import gamemath
import gfxrendertypes

proc setupForStandardUIDrawing(T: typedesc[ScreenSetupCleanupHelper], client: ClientInstance, context: var MceRenderContext) {.impl: "screensetupcleanuphelper_setupForStandardUIDrawing".} =
  let width = client.getUIWidth()
  let height = client.getUIHeight()
  let inverse = GuiData.getInvGuiScale()
  var scaledWidth = float32(width) * inverse
  var scaledHeight = float32(height) * inverse
  if AppPlatform.singleton().getUIScalingRules() != UIScalingRules.Desktop:
    scaledWidth = float32(cvttss2si32(scaledWidth))
    scaledHeight = float32(cvttss2si32(scaledHeight))
  let projection = MatrixStack.Projection.getTop()
  let scaleX = 2'f32 / scaledWidth
  let scaleY = 2'f32 / -scaledHeight
  projection.m[0] = scaleX
  projection.m[2] = 0'f32
  projection.m[1] = 0'f32
  projection.m[4] = 0'f32
  projection.m[3] = 0'f32
  projection.m[5] = scaleY
  projection.m[7] = 0'f32
  projection.m[6] = 0'f32
  projection.m[9] = 0'f32
  projection.m[8] = 0'f32
  projection.m[10] = cast[float32](0xbb03126f'u32)
  projection.m[11] = 0'f32
  projection.m[12] = -1'f32
  projection.m[13] = 1'f32
  projection.m[14] = -1'f32
  projection.m[15] = 1'f32
  context.setViewport(uint32(width), uint32(height), 0'f32, 1'f32)
  MatrixStack.View.getTop()[] = Matrix.IDENTITY

proc setupForVRDrawing(T: typedesc[ScreenSetupCleanupHelper], client: ClientInstance, constants: MceWorldConstantsHolographic) {.impl: "screensetupcleanuphelper_setupForVRDrawing".} =
  let holo = client.getHoloInput()
  var first = holo.getTransform(TransformSpace(0xf), TransformSpace(0x15), TransformSpace(0))
  var second = holo.getTransform(TransformSpace(0xf), TransformSpace(0x16), TransformSpace(0))
  var third = holo.getTransform(TransformSpace(0x15), TransformSpace(0x17), TransformSpace(0))
  var fourth = holo.getTransform(TransformSpace(0x16), TransformSpace(0x18), TransformSpace(0))
  constants.setViewProjOverrides(first, third, second, fourth)

proc cleanupFromVRDrawing(T: typedesc[ScreenSetupCleanupHelper], constants: MceWorldConstantsHolographic) {.impl: "screensetupcleanuphelper_cleanupFromVRDrawing".} =
  constants.resetViewProjOverride()

proc computeGazeToHeadLockedRotation(T: typedesc[ScreenSetupCleanupHelper], client: ClientInstance, a1: var Vec3, a2: float32, a3: float32): Matrix {.impl: "screensetupcleanuphelper_computeGazeToHeadLockedRotation".} =
  const eps = 9.999999747378752e-05'f32
  let one = 1.0'f32
  let vx = a1.x
  let vy = a1.y
  let vz = a1.z
  var gaze = Matrix.IDENTITY
  var head = Matrix.IDENTITY
  var rx, ry, rz: float32
  let flat = sqrt(vx * vx + vz * vz)
  if flat >= eps:
    let inv = one / flat
    rx = vz * inv
    rz = inv * -vx
    ry = 0.0'f32
  else:
    rx = Vec3.ZERO.x
    ry = Vec3.ZERO.y
    rz = Vec3.ZERO.z
  gaze.m[0] = rx
  gaze.m[1] = ry
  gaze.m[2] = rz
  gaze.m[3] = 0.0'f32
  gaze.m[4] = rz * vy - ry * vz
  gaze.m[5] = rx * vz - rz * vx
  gaze.m[6] = ry * vx - rx * vy
  gaze.m[7] = 0.0'f32
  gaze.m[8] = vx
  gaze.m[9] = vy
  gaze.m[10] = vz
  gaze.m[11] = 0.0'f32
  let side = client.getHoloInput().getTransformXDir(TransformSpace(0x10), TransformSpace(9), TransformSpace(0))
  let cx = side.x
  let cy = side.y
  let cz = side.z
  let yx = cz * vy - cy * vz
  let yy = vz * cx - cz * vx
  let yz = vx * cy - vy * cx
  var zx = yz * cy - yy * cz
  var zy = cz * yx - yz * cx
  var zz = cx * yy - cy * yx
  let length = sqrt((zz * zz + zx * zx) + zy * zy)
  if length >= eps:
    let inv = one / length
    zx = zx * inv
    zy = zy * inv
    zz = zz * inv
  else:
    zx = Vec3.ZERO.x
    zy = Vec3.ZERO.y
    zz = Vec3.ZERO.z
  head.m[0] = cx
  head.m[1] = cy
  head.m[2] = cz
  head.m[3] = 0.0'f32
  head.m[4] = yx
  head.m[5] = yy
  head.m[6] = yz
  head.m[7] = 0.0'f32
  head.m[8] = zx
  head.m[9] = zy
  head.m[10] = zz
  head.m[11] = 0.0'f32
  let y = a1.y
  let lower = if y > -1.0'f32: y else: -1.0'f32
  let pitch = arccos(if one < y: one else: lower)
  let angle = abs(90.0'f32 - Math.RADDEG * pitch)
  result = Matrix.IDENTITY
  if angle > a3:
    result = head
  elif not (angle >= a2):
    result = gaze
  else:
    let t = (angle - a2) / (a3 - a2)
    MceMathUtility.interpolateTransforms(result, gaze, head, ((-2.0'f32 * t + 3.0'f32) * t) * t)
