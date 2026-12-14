import api

proc construct(self: TemplateStructurePiece, genDepth: int32) {.impl: "templatestructurepiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = genDepth
  self.tmpl = nil
  construct(self.settings)
  self.templatePosition = BlockPos()
  self.settings.setIgnoreEntities(true)
  self.settings.setIgnoreBlock(Block.mAir)

proc setup(self: TemplateStructurePiece, tmpl: StructureTemplate, settings: StructureSettings, pos: BlockPos) {.impl: "templatestructurepiece_setup".} =
  self.tmpl = tmpl
  self.settings = settings
  self.templatePosition = pos
  self.orientation = 2
  self.setBoundingBoxFromTemplate()

proc setBoundingBoxFromTemplate(self: TemplateStructurePiece) {.impl: "templatestructurepiece_setBoundingBoxFromTemplate".} =
  let rotation = self.settings.getRotation()
  let rot = int32(rotation)
  let size = self.tmpl.getSize(rotation)
  let mirror = int32(self.settings.getMirror())
  self.boundingBox = BoundingBox(x0: 0, y0: 0, z0: 0, x1: size.x, y1: size.y -% 1, z1: size.z)
  if rot == 3:
    self.boundingBox.z0 = 0 -% size.z
    self.boundingBox.z1 = 0
  elif rot == 2:
    self.boundingBox.x0 = 0 -% size.x
    self.boundingBox.z0 = 0 -% size.z
    self.boundingBox.x1 = 0
    self.boundingBox.z1 = 0
  elif rot == 1:
    self.boundingBox.x0 = 0 -% size.x
    self.boundingBox.x1 = 0
  var shift = BlockPos.ZERO
  var shifted = true
  if mirror == 1:
    if (rot or 2) == 3:
      shift = shift.relative(RotationUtil.rotate(rotation, 2), size.x)
    elif rot == 2:
      shift = shift.relative(3, size.z)
    else:
      shift = shift.relative(2, size.z)
  elif mirror == 2:
    if (rot or 2) == 3:
      shift = shift.relative(RotationUtil.rotate(rotation, 4), size.z)
    elif rot == 2:
      shift = shift.relative(5, size.x)
    else:
      shift = shift.relative(4, size.x)
  else:
    shifted = false
  if shifted:
    self.boundingBox.x0 = self.boundingBox.x0 +% shift.x
    self.boundingBox.z0 = self.boundingBox.z0 +% shift.z
    self.boundingBox.x1 = self.boundingBox.x1 +% shift.x
    self.boundingBox.z1 = self.boundingBox.z1 +% shift.z
  self.boundingBox.x0 = self.boundingBox.x0 +% self.templatePosition.x
  self.boundingBox.y0 = self.boundingBox.y0 +% self.templatePosition.y
  self.boundingBox.z0 = self.boundingBox.z0 +% self.templatePosition.z
  self.boundingBox.x1 = self.boundingBox.x1 +% self.templatePosition.x
  self.boundingBox.y1 = self.boundingBox.y1 +% self.templatePosition.y
  self.boundingBox.z1 = self.boundingBox.z1 +% self.templatePosition.z

proc addAdditionalSaveData(self: TemplateStructurePiece, tag: CompoundTag) {.impl: "templatestructurepiece_addAdditionalSaveData".} =
  var adder: ListTagIntAdder
  discard adder.call(self.templatePosition.x)
  discard adder.call(self.templatePosition.y)
  discard adder.call(self.templatePosition.z)
  tag.put("TemplatePosition", adder.tag)

proc readAdditionalSaveData(self: TemplateStructurePiece, tag: CompoundTag) {.impl: "templatestructurepiece_readAdditionalSaveData".} =
  let r1 = tag.getList("TemplatePosition")
  self.templatePosition.x = r1.getInt(0)
  self.templatePosition.y = r1.getInt(1)
  self.templatePosition.z = r1.getInt(2)

proc postProcess(self: TemplateStructurePiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "templatestructurepiece_postProcess".} =
  if self.tmpl == nil:
    return false
  self.settings.setBoundingBox(box)
  self.tmpl.placeInWorld(region, self.templatePosition, self.settings)
  let markers = self.tmpl.getMarkers(self.templatePosition, self.settings)
  var id = markers.firstNode()
  while id != 0:
    self.handleDataMarker(markers.nodeVal(id), markers.nodeKey(id), region, random, box)
    id = markers.nextNode(id)
  true

proc moveBoundingBox(self: TemplateStructurePiece, dx: int32, dy: int32, dz: int32) {.impl: "templatestructurepiece_moveBoundingBox".} =
  self.boundingBox.x0 = self.boundingBox.x0 +% dx
  self.boundingBox.y0 = self.boundingBox.y0 +% dy
  self.boundingBox.z0 = self.boundingBox.z0 +% dz
  self.boundingBox.x1 = self.boundingBox.x1 +% dx
  self.boundingBox.y1 = self.boundingBox.y1 +% dy
  self.boundingBox.z1 = self.boundingBox.z1 +% dz
  self.templatePosition.x = self.templatePosition.x +% dx
  self.templatePosition.y = self.templatePosition.y +% dy
  self.templatePosition.z = self.templatePosition.z +% dz

proc destruct(self: TemplateStructurePiece) {.impl: "templatestructurepiece_destruct".} =
  discard
