import api
import gfxmodelstypes

proc construct(self: PlayerModel, geometry: GeometryPtr, geometry2: GeometryPtr) {.impl: "playermodel_construct".} =
  construct(HumanoidModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "player")
  self.playerAlphatestMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "player_alphatest")
  construct(self.rightSleeve, 0, 0, 64, 32)
  construct(self.leftSleeve, 0, 0, 64, 32)
  construct(self.leftPants, 0, 0, 64, 32)
  construct(self.leftLegging, 0, 0, 64, 32)
  construct(self.leftSock, 0, 0, 64, 32)
  construct(self.leftBoot, 0, 0, 64, 32)
  construct(self.rightPants, 0, 0, 64, 32)
  construct(self.rightLegging, 0, 0, 64, 32)
  construct(self.rightSock, 0, 0, 64, 32)
  construct(self.rightBoot, 0, 0, 64, 32)
  construct(self.jacket, 0, 0, 64, 32)
  construct(self.belt, 0, 0, 64, 32)
  construct(self.cape, 0, 0, 64, 32)
  construct(self.helmet, 0, 0, 64, 32)
  construct(self.bodyArmor, 0, 0, 64, 32)
  construct(self.leftArmArmor, 0, 0, 64, 32)
  construct(self.rightArmArmor, 0, 0, 64, 32)
  self.registerParts(self.rightSleeve)
  self.registerParts(self.leftSleeve)
  self.registerParts(self.leftPants)
  self.registerParts(self.rightPants)
  self.registerParts(self.jacket)
  self.registerParts(self.cape)
  self.registerParts(self.helmet)
  self.registerParts(self.bodyArmor)
  self.registerParts(self.leftArmArmor)
  self.registerParts(self.rightArmArmor)
  self.registerParts(self.rightLegging)
  self.registerParts(self.leftLegging)
  self.registerParts(self.rightSock)
  self.registerParts(self.leftSock)
  self.registerParts(self.rightBoot)
  self.registerParts(self.leftBoot)
  self.registerParts(self.belt)
  self.activeMaterial = addr self.defaultMaterial
  discard self.helmet.load(geometry, "helmet", nil)
  discard self.bodyArmor.load(geometry, "bodyArmor", nil)
  discard self.leftArmArmor.load(geometry, "leftArmArmor", nil)
  discard self.rightArmArmor.load(geometry, "rightArmArmor", nil)
  discard self.rightSleeve.load(geometry, "rightSleeve", nil)
  discard self.leftSleeve.load(geometry, "leftSleeve", nil)
  discard self.rightPants.load(geometry, "rightPants", nil)
  discard self.leftPants.load(geometry, "leftPants", nil)
  discard self.rightLegging.load(geometry, "rightLegging", nil)
  discard self.leftLegging.load(geometry, "leftLegging", nil)
  discard self.rightSock.load(geometry, "rightSock", nil)
  discard self.leftSock.load(geometry, "leftSock", nil)
  discard self.rightBoot.load(geometry, "rightBoot", nil)
  discard self.leftBoot.load(geometry, "leftBoot", nil)
  discard self.jacket.load(geometry, "jacket", nil)
  discard self.cape.load(geometry2, "cape", nil)
  discard self.belt.load(geometry, "belt", nil)
  self.helmet.material = addr self.playerAlphatestMaterial
  self.hat.material = addr self.playerAlphatestMaterial
  self.rightSleeve.material = addr self.playerAlphatestMaterial
  self.leftSleeve.material = addr self.playerAlphatestMaterial
  self.rightPants.material = addr self.playerAlphatestMaterial
  self.rightLegging.material = addr self.playerAlphatestMaterial
  self.rightSock.material = addr self.playerAlphatestMaterial
  self.rightBoot.material = addr self.playerAlphatestMaterial
  self.leftPants.material = addr self.playerAlphatestMaterial
  self.leftLegging.material = addr self.playerAlphatestMaterial
  self.leftSock.material = addr self.playerAlphatestMaterial
  self.leftBoot.material = addr self.playerAlphatestMaterial
  self.jacket.material = addr self.playerAlphatestMaterial
  self.cape.material = addr self.playerAlphatestMaterial
  self.bodyArmor.material = addr self.playerAlphatestMaterial
  self.leftArmArmor.material = addr self.playerAlphatestMaterial
  self.rightArmArmor.material = addr self.playerAlphatestMaterial
  self.belt.material = addr self.playerAlphatestMaterial

proc render(self: PlayerModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "playermodel_render".} =
  var helmetItem: ItemInstance
  var chestItem: ItemInstance
  var legsItem: ItemInstance
  var bootsItem: ItemInstance
  construct(helmetItem, Mob(entity).getArmor(ArmorSlot(0))[])
  construct(legsItem, Mob(entity).getArmor(ArmorSlot(2))[])
  construct(bootsItem, Mob(entity).getArmor(ArmorSlot(3))[])
  construct(chestItem, Mob(entity).getArmor(ArmorSlot(1))[])
  let headVisible = self.head.visible
  var pumpkin = false
  if not helmetItem.valid:
    pumpkin = false
  elif helmetItem.item.isNil:
    pumpkin = false
  elif not helmetItem.isNull():
    pumpkin = helmetItem.blockObj == Block.mPumpkin
  self.head.visible = not pumpkin
  HumanoidModel_render(self, entity, time, r, bob, yRot, xRot, scale)
  self.head.visible = headVisible
  Model.copyModelPart(self.head, self.helmet)
  self.copyModelPartsExceptHead()
  self.leftPants.render(self, scale, false)
  self.rightPants.render(self, scale, false)
  self.leftSleeve.render(self, scale, false)
  self.rightSleeve.render(self, scale, false)
  self.jacket.render(self, scale, false)
  if helmetItem.isNull():
    self.helmet.render(self, scale, false)
  if legsItem.isNull():
    self.leftLegging.render(self, scale, false)
    self.rightLegging.render(self, scale, false)
  if bootsItem.isNull():
    self.leftBoot.render(self, scale, false)
    self.rightBoot.render(self, scale, false)
  if legsItem.isNull():
    if bootsItem.isNull():
      self.leftSock.render(self, scale, false)
      self.rightSock.render(self, scale, false)
  if chestItem.isNull():
    self.bodyArmor.render(self, scale, false)
    self.leftArmArmor.render(self, scale, false)
    self.rightArmArmor.render(self, scale, false)
  if chestItem.isNull():
    if legsItem.isNull():
      self.belt.render(self, scale, false)

proc copyModelPartsExceptHead(self: PlayerModel) {.impl: "playermodel_copyModelPartsExceptHead".} =
  Model.copyModelPart(self.leftLeg, self.leftPants)
  Model.copyModelPart(self.rightLeg, self.rightPants)
  Model.copyModelPart(self.leftLeg, self.leftLegging)
  Model.copyModelPart(self.rightLeg, self.rightLegging)
  Model.copyModelPart(self.leftLeg, self.leftSock)
  Model.copyModelPart(self.rightLeg, self.rightSock)
  Model.copyModelPart(self.leftLeg, self.leftBoot)
  Model.copyModelPart(self.rightLeg, self.rightBoot)
  Model.copyModelPart(self.leftArm, self.leftSleeve)
  Model.copyModelPart(self.rightArm, self.rightSleeve)
  Model.copyModelPart(self.body, self.jacket)
  Model.copyModelPart(self.body, self.bodyArmor)
  Model.copyModelPart(self.body, self.belt)
  Model.copyModelPart(self.leftArm, self.leftArmArmor)
  Model.copyModelPart(self.rightArm, self.rightArmArmor)

proc renderCape(self: PlayerModel, scale: float32) {.impl: "playermodel_renderCape".} =
  self.cape.render(self, scale, false)

proc setupAnim(self: PlayerModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "playermodel_setupAnim".} =
  HumanoidModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  self.copyModelPartsExceptHead()

proc renderGui(self: PlayerModel, entity: Entity, a1: float32, a2: bool, a3: float32, a4: float32) {.impl: "playermodel_renderGui".} =
  self.setupAnim(a1, 0.01'f32, 0.0'f32, a3, a4, 1.0'f32)
  setGuiShaderConstants()
  self.head.render(self, 1.0'f32, false)
  self.body.render(self, 1.0'f32, false)
  self.rightArm.render(self, 1.0'f32, false)
  self.leftArm.render(self, 1.0'f32, false)
  self.rightLeg.render(self, 1.0'f32, false)
  self.leftLeg.render(self, 1.0'f32, false)
  self.hat.render(self, 1.0'f32, false)
  Model.copyModelPart(self.head, self.helmet)
  self.copyModelPartsExceptHead()
  self.leftPants.render(self, 1.0'f32, false)
  self.rightPants.render(self, 1.0'f32, false)
  self.leftLegging.render(self, 1.0'f32, false)
  self.rightLegging.render(self, 1.0'f32, false)
  self.leftSock.render(self, 1.0'f32, false)
  self.rightSock.render(self, 1.0'f32, false)
  self.leftBoot.render(self, 1.0'f32, false)
  self.rightBoot.render(self, 1.0'f32, false)
  self.leftSleeve.render(self, 1.0'f32, false)
  self.rightSleeve.render(self, 1.0'f32, false)
  self.jacket.render(self, 1.0'f32, false)
  self.helmet.render(self, 1.0'f32, false)
  self.bodyArmor.render(self, 1.0'f32, false)
  self.leftArmArmor.render(self, 1.0'f32, false)
  self.rightArmArmor.render(self, 1.0'f32, false)
  self.belt.render(self, 1.0'f32, false)

proc getRightSleeve(self: PlayerModel): var ModelPart {.impl: "playermodel_getRightSleeve".} =
  self.rightSleeve

proc getLeftSleeve(self: PlayerModel): var ModelPart {.impl: "playermodel_getLeftSleeve".} =
  self.leftSleeve

proc getCape(self: PlayerModel): var ModelPart {.impl: "playermodel_getCape".} =
  self.cape

proc destruct(self: PlayerModel) {.impl: "playermodel_destruct".} =
  destruct(self.rightArmArmor)
  destruct(self.leftArmArmor)
  destruct(self.bodyArmor)
  destruct(self.helmet)
  destruct(self.cape)
  destruct(self.belt)
  destruct(self.jacket)
  destruct(self.rightBoot)
  destruct(self.rightSock)
  destruct(self.rightLegging)
  destruct(self.rightPants)
  destruct(self.leftBoot)
  destruct(self.leftSock)
  destruct(self.leftLegging)
  destruct(self.leftPants)
  destruct(self.leftSleeve)
  destruct(self.rightSleeve)
  destruct(self.playerAlphatestMaterial)
  destruct(self.defaultMaterial)
  HumanoidModel_destruct(self)
