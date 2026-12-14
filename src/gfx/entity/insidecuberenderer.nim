import gamemath
import gfxentitytypes
import api

proc floorInt(v: float32): int32 =
  result = ftoi(v)
  if v < float32(result):
    result = result -% 1

proc construct(self: InsideCubeRenderer, a0: ClientInstance) {.impl: "insidecuberenderer_construct".} =
  construct(AppPlatformListener(self))
  self.clientInstance = a0
  self.plane = Vec4(x: 0, y: 0, z: 1, w: 0)
  self.planePoint = Vec3()
  construct(self.cubeMesh)
  self.material = newMceMaterialPtr()
  self.unk98 = false
  var material = MceRenderMaterialGroup.switchable.getMaterial("terrain_inside_block")
  self.material.assign(material)
  destruct(material)
  self.rebuildCubeMesh()

proc rebuildCubeMesh(self: InsideCubeRenderer) {.impl: "insidecuberenderer_rebuildCubeMesh".} =
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(2), 0x18'i32)
  let unitX = Vec3.UNIT_X
  let unitY = Vec3.UNIT_Y
  let unitZ = Vec3.UNIT_Z
  tessellator.vertex(Vec3.ZERO)
  tessellator.vertex(unitX)
  tessellator.vertex(Vec3(x: unitZ.x + unitX.x, y: unitZ.y + unitX.y, z: unitZ.z + unitX.z))
  tessellator.vertex(unitZ)
  tessellator.vertex(unitY)
  tessellator.vertex(Vec3(x: unitX.x + unitY.x, y: unitX.y + unitY.y, z: unitX.z + unitY.z))
  tessellator.vertex(Vec3(x: unitX.x + unitY.x + unitZ.x, y: unitX.y + unitY.y + unitZ.y, z: unitX.z + unitY.z + unitZ.z))
  tessellator.vertex(Vec3(x: unitZ.x + unitY.x, y: unitZ.y + unitY.y, z: unitZ.z + unitY.z))
  tessellator.beginIndices(0'i32)
  tessellator.quad(3'u32, 2'u32, 1'u32, 0'u32)
  tessellator.quad(4'u32, 5'u32, 6'u32, 7'u32)
  tessellator.quad(0'u32, 1'u32, 5'u32, 4'u32)
  tessellator.quad(1'u32, 2'u32, 6'u32, 5'u32)
  tessellator.quad(2'u32, 3'u32, 7'u32, 6'u32)
  tessellator.quad(3'u32, 0'u32, 4'u32, 7'u32)
  var mesh = tessellator.`end`(nil, false)
  self.cubeMesh.assign(mesh)
  destruct(mesh)

proc destruct(self: InsideCubeRenderer) {.impl: "insidecuberenderer_destruct".} =
  destruct(self.material)
  destruct(self.cubeMesh)
  AppPlatformListener_destruct(self)

proc render(self: InsideCubeRenderer, partialTicks: float32) {.impl: "insidecuberenderer_render".} =
  let client = self.clientInstance
  if not client.getLocalPlayer().isRiding():
    if client.isLivingroomMode():
      return
    if client.isHoloRealityMode():
      if client.isRealityFullVRMode():
        if not client.getHoloInput().isFeatureEnabled(0x40'u32):
          return
      if not client.isRealityFullVRMode():
        if not client.getHoloInput().isFeatureEnabled(0x20'u32):
          return
  var center: Vec3
  var origin: Vec3
  var radius: float32
  if not client.isRealityFullVRMode():
    let position = client.getCameraEntity().getInterpolatedPosition(partialTicks)
    center = position
    origin = position
    radius = 0.25'f32
  else:
    let toWorld = client.getHoloInput().getTransform(TransformSpace(0xf), TransformSpace(1), TransformSpace(10))
    let leftEye = client.getHoloInput().getTransform(TransformSpace(0x15), TransformSpace(0xf), TransformSpace(0))
    let rightEye = client.getHoloInput().getTransform(TransformSpace(0x16), TransformSpace(0xf), TransformSpace(0))
    let first = glmMul(toWorld, leftEye)
    let second = glmMul(toWorld, rightEye)
    let midX = (second.m[12] + first.m[12]) * 0.5'f32
    let midY = (second.m[13] + first.m[13]) * 0.5'f32
    let midZ = (second.m[14] + first.m[14]) * 0.5'f32
    let adjust = client.getLevelRenderer().getLevelRendererPlayer().getComfortRenderAdj()
    center = Vec3(x: midX + adjust.x, y: midY + adjust.y, z: midZ + adjust.z)
    let dx = second.m[12] - first.m[12]
    let dy = second.m[13] - first.m[13]
    let dz = second.m[14] - first.m[14]
    radius = sqrt(dz * dz + dx * dx + dy * dy) * 0.5'f32 + 0.25'f32
    origin = client.getHoloInput().getTransformTranslation(TransformSpace(2), TransformSpace(1), TransformSpace(0))
  var blocks: seq[Vec3]
  var everything = true
  if not client.isHoloRealityMode() or not client.isRealityFullVRMode():
    if not client.getLocalPlayer().isRiding():
      everything = false
      if client.isVRTransitioning():
        self.determineBlocksToRenderTransition(blocks)
  if everything:
    self.determineBlocksToRender(blocks, center, radius)
  let color = Color(r: 0, g: 0, b: 0, a: 1)
  for i in 0 ..< blocks.len:
    let cube = blocks[i]
    let adjust = client.getLevelRenderer().getLevelRendererPlayer().getComfortRenderAdj()
    var mref = MatrixStack.World.pushIdentity()
    let m = mref.deref()
    m.m[12] = (cube.x - origin.x) - adjust.x
    m.m[13] = (cube.y - origin.y) - adjust.y
    m.m[14] = (cube.z - origin.z) - adjust.z
    ShaderColor.currentShaderColor.setColor(color)
    self.cubeMesh.render(self.material, 0'u32, 0'u32)
    destruct(mref)

proc determineBlocksToRender(self: InsideCubeRenderer, blocks: var seq[Vec3], pos: Vec3, radius: float32) {.impl: "insidecuberenderer_determineBlocksToRender".} =
  let x = floorInt(pos.x)
  var y = floorInt(pos.y)
  let z = floorInt(pos.z)
  if y < 1:
    y = 1
  let camera = self.clientInstance.getCameraEntity()
  self.unk98 = false
  var solid: array[27, bool]
  var passable = false
  for dx in -1'i32 .. 1'i32:
    for dy in -1'i32 .. 1'i32:
      for dz in -1'i32 .. 1'i32:
        let index = (dz + 1) + (dy + 1) * 3 + (dx + 1) * 9
        let blockPos = BlockPos(x: x +% dx, y: y +% dy, z: z +% dz)
        if camera.getRegion().getBlock(blockPos.x, blockPos.y, blockPos.z).blockId.value == BlockID.AIR.value:
          solid[index] = false
        else:
          let considered = camera.getRegion().isConsideredSolidBlock(blockPos)
          solid[index] = considered
          if not considered:
            passable = true
          elif dz == 0 and dy == 0 and dx == 0:
            self.unk98 = true
  let reach = 1'f32 + radius
  var fx = -1'f32
  for dx in -1'i32 .. 1'i32:
    let outX = float32(dx +% x)
    var fy = -1'f32
    for dy in -1'i32 .. 1'i32:
      let outY = float32(dy +% y)
      var fz = -1'f32
      for dz in -1'i32 .. 1'i32:
        let index = (dz + 1) + (dy + 1) * 3 + (dx + 1) * 9
        if passable:
          if solid[index]:
            blocks.add(Vec3(x: outX, y: outY, z: float32(dz +% z)))
        else:
          if not ((fx + float32(x)) - radius > pos.x) and not ((fy + float32(y)) - radius > pos.y):
            if pos.z <= fz + float32(z) + reach and pos.y <= fy + float32(y) + reach and
                pos.x <= fx + float32(x) + reach and not ((fz + float32(z)) - radius > pos.z) and solid[index]:
              blocks.add(Vec3(x: outX, y: outY, z: float32(dz +% z)))
          fz = fz + 1'f32
      fy = fy + 1'f32
    fx = fx + 1'f32

proc determineBlocksToRenderTransition(self: InsideCubeRenderer, blocks: var seq[Vec3]) {.impl: "insidecuberenderer_determineBlocksToRenderTransition".} =
  let camera = self.clientInstance.getCameraEntity()
  let x = floorInt(self.planePoint.x)
  let y = floorInt(self.planePoint.y)
  let z = floorInt(self.planePoint.z)
  let reach = (abs(self.plane.z) + abs(self.plane.x) + abs(self.plane.y)) * 0.5'f32
  var fx = float32(x -% 3) + 0.5'f32
  let startY = float32(y -% 2) + 0.5'f32
  let startZ = float32(z -% 3) + 0.5'f32
  for dx in -3'i32 .. 3'i32:
    var fy = startY
    for dy in -2'i32 .. 2'i32:
      var fz = startZ
      for dz in -3'i32 .. 3'i32:
        if not (abs((self.plane.z * fz + self.plane.x * fx + self.plane.y * fy) - self.plane.w) > reach):
          let blockPos = BlockPos(x: dx +% x, y: dy +% y, z: dz +% z)
          if camera.getRegion().getBlock(blockPos.x, blockPos.y, blockPos.z).blockId.value != BlockID.AIR.value:
            if camera.getRegion().isConsideredSolidBlock(blockPos):
              blocks.add(Vec3(x: float32(blockPos.x), y: float32(blockPos.y), z: float32(blockPos.z)))
        fz = fz + 1'f32
      fy = fy + 1'f32
    fx = fx + 1'f32

proc renderSpecificCube(self: InsideCubeRenderer, pos: var Vec3, color: var Color) {.impl: "insidecuberenderer_renderSpecificCube".} =
  var mref = MatrixStack.World.pushIdentity()
  let m = mref.deref()
  m.m[12] = pos.x
  m.m[13] = pos.y
  m.m[14] = pos.z
  ShaderColor.currentShaderColor.setColor(color)
  self.cubeMesh.render(self.material, 0'u32, 0'u32)
  destruct(mref)

proc onAppSuspended(self: InsideCubeRenderer) {.impl: "insidecuberenderer_onAppSuspended".} =
  self.cubeMesh.reset()

proc onAppResumed(self: InsideCubeRenderer) {.impl: "insidecuberenderer_onAppResumed".} =
  self.rebuildCubeMesh()
