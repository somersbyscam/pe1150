import api
import ui/container/uicontainertypes

proc construct(self: BeaconContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "beaconcontainermanagermodel_construct".} =
  construct(LevelContainerManagerModel(self), containerId, player, pos, BlockEntityType(0x15))
  BeaconContainerManagerModel_init(self)

proc destruct(self: BeaconContainerManagerModel) {.impl: "beaconcontainermanagermodel_destruct".} =
  self.paymentContainerModel.reset()
  LevelContainerManagerModel_destruct(self)

proc effectIdAt(self: BeaconContainerManagerModel, index: int32): tuple[valid: bool, id: int32] =
  let effects = BeaconBlockEntity.getEffects()
  let count = int32(effects[].len)
  if count == index:
    return (true, self.selectedPrimaryEffect)
  if count < index:
    return (false, 0'i32)
  (true, effects[][index].getId())

proc copyEffectsFrom(self: BeaconContainerManagerModel, beacon: BeaconBlockEntity) =
  self.primaryEffect = beacon.primaryEffect
  self.secondaryEffect = beacon.secondaryEffect
  self.selectedPrimaryEffect = beacon.primaryEffect
  self.selectedSecondaryEffect = beacon.secondaryEffect
  self.effectsChanged = false

proc init(self: BeaconContainerManagerModel) {.impl: "beaconcontainermanagermodel_init".} =
  self.secondaryEffect = 0
  self.primaryEffect = 0
  self.selectedSecondaryEffect = 0
  self.selectedPrimaryEffect = 0
  self.effectsChanged = false
  self.setContainerType(ContainerType(0xd))
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  let filter = proc (item: ItemInstance): bool {.closure, raises: [].} =
    BeaconBlockEntity.isPaymentItem(item)
  self.addContainer(createModel(newFilteredInventoryContainerModel(cenCombinedHotbarAndInventory, 0x24, self.player, 9, filter)))
  let beacon = self.getBlockEntity()
  if beacon != nil:
    let payment = createModel(newLevelContainerModel(cenBeaconPayment, 1, self.player, 0, betBeacon, self.getBlockPos()))
    self.addContainer(payment)
    self.paymentContainerModel = weak(ContainerModel(payment))
    let again = self.getBlockEntity()
    if again != nil:
      self.copyEffectsFrom(again)

proc getBlockEntity(self: BeaconContainerManagerModel): BeaconBlockEntity {.impl: "beaconcontainermanagermodel_getBlockEntity".} =
  let blockEntity = LevelContainerManagerModel(self).getBlockEntity()
  if blockEntity == nil or blockEntity.getType() != betBeacon:
    return nil
  BeaconBlockEntity(blockEntity)

proc resetSelectionState(self: BeaconContainerManagerModel) {.impl: "beaconcontainermanagermodel_resetSelectionState".} =
  let beacon = self.getBlockEntity()
  if beacon != nil:
    self.copyEffectsFrom(beacon)

proc isPaymentAvailable(self: BeaconContainerManagerModel): bool {.impl: "beaconcontainermanagermodel_isPaymentAvailable".} =
  let model = self.paymentContainerModel.lock()
  if model == nil:
    return false
  BeaconBlockEntity.isPaymentItem(model.getItem(0))

proc haveEffectsChanged(self: BeaconContainerManagerModel): bool {.impl: "beaconcontainermanagermodel_haveEffectsChanged".} =
  self.effectsChanged

proc isTierAvailable(self: BeaconContainerManagerModel, tier: int32): bool {.impl: "beaconcontainermanagermodel_isTierAvailable".} =
  let beacon = self.getBlockEntity()
  if beacon == nil:
    return false
  tier <= beacon.numLevels

proc isTierSelected(self: BeaconContainerManagerModel, tier: int32): bool {.impl: "beaconcontainermanagermodel_isTierSelected".} =
  let beacon = self.getBlockEntity()
  if beacon == nil:
    return false
  beacon.primaryTier == tier or beacon.secondaryTier == tier

proc hasPrimarySelection(self: BeaconContainerManagerModel): bool {.impl: "beaconcontainermanagermodel_hasPrimarySelection".} =
  self.selectedPrimaryEffect != 0

proc hasSecondarySelection(self: BeaconContainerManagerModel): bool {.impl: "beaconcontainermanagermodel_hasSecondarySelection".} =
  self.selectedSecondaryEffect != 0

proc confirmTransaction(self: BeaconContainerManagerModel) {.impl: "beaconcontainermanagermodel_confirmTransaction".} =
  if self.effectsChanged and self.confirmPayment():
    let beacon = self.getBlockEntity()
    if beacon != nil:
      discard beacon.setPrimaryEffect(self.selectedPrimaryEffect)
      discard beacon.setSecondaryEffect(self.selectedSecondaryEffect)
      let again = self.getBlockEntity()
      if again != nil:
        self.copyEffectsFrom(again)
      if self.player.getLevel().isClientSide():
        self.sendBeaconPaymentPacket(beacon)

proc confirmPayment(self: BeaconContainerManagerModel): bool {.impl: "beaconcontainermanagermodel_confirmPayment".} =
  let model = self.paymentContainerModel.lock()
  if model == nil:
    return false
  var item = initItemInstance(model.getItem(0))
  if not (item.valid and item.item != nil and not item.isNull()):
    return false
  item.remove(1)
  model.setItem(0, item)
  true

proc sendBeaconPaymentPacket(self: BeaconContainerManagerModel, beacon: BeaconBlockEntity) {.impl: "beaconcontainermanagermodel_sendBeaconPaymentPacket".} =
  let packet = BlockEntityDataPacket(unk4: 2, unk8: 1, pos: beacon.getPosition(), data: newCompoundTag(beacon.getBeaconData()))
  self.player.getLevel().getPacketSender().send(packet)

proc cancelTransaction(self: BeaconContainerManagerModel) {.impl: "beaconcontainermanagermodel_cancelTransaction".} =
  discard

proc getEffectId(self: BeaconContainerManagerModel, index: int32): int32 {.impl: "beaconcontainermanagermodel_getEffectId".} =
  if self.getBlockEntity() == nil:
    return 0
  self.effectIdAt(index).id

proc selectEffect(self: BeaconContainerManagerModel, index: int32, secondary: bool) {.impl: "beaconcontainermanagermodel_selectEffect".} =
  let beacon = self.getBlockEntity()
  if beacon == nil or beacon.getMaxSelections() == 0:
    return
  if self.getBlockEntity() == nil:
    return
  let found = self.effectIdAt(index)
  if not found.valid or found.id == 0:
    return
  var id = found.id
  if secondary:
    self.selectedSecondaryEffect = id
    id = self.selectedPrimaryEffect
  else:
    self.selectedPrimaryEffect = id
  self.effectsChanged = false
  if self.primaryEffect != id or self.secondaryEffect != self.selectedSecondaryEffect:
    self.effectsChanged = true

proc getEffectHoverName(self: BeaconContainerManagerModel, index: int32, secondary: bool): string {.impl: "beaconcontainermanagermodel_getEffectHoverName".} =
  if self.getBlockEntity() == nil:
    return ""
  let found = self.effectIdAt(index)
  if not found.valid or found.id == 0:
    return ""
  result = I18n.get(MobEffect.getById(found.id).getDescriptionId())
  if self.selectedPrimaryEffect == found.id and secondary:
    result.add " " & I18n.get("potion.potency.1")

proc isSelected(self: BeaconContainerManagerModel, index: int32, secondary: bool): bool {.impl: "beaconcontainermanagermodel_isSelected".} =
  if self.getBlockEntity() == nil:
    return false
  let found = self.effectIdAt(index)
  if not found.valid or found.id == 0:
    return false
  let beacon = self.getBlockEntity()
  if beacon == nil:
    return false
  if secondary:
    beacon.isSecondaryAvailable() and self.selectedSecondaryEffect == found.id
  else:
    beacon.isEffectAvailable(found.id) and self.selectedPrimaryEffect == found.id

proc isSecondaryEffect(self: BeaconContainerManagerModel, index: int32): bool {.impl: "beaconcontainermanagermodel_isSecondaryEffect".} =
  if self.getBlockEntity() == nil:
    return false
  let found = self.effectIdAt(index)
  found.valid and found.id != 0 and self.selectedPrimaryEffect == found.id

proc isActive(self: BeaconContainerManagerModel): bool {.impl: "beaconcontainermanagermodel_isActive".} =
  let beacon = self.getBlockEntity()
  if beacon == nil:
    return false
  beacon.isActive()

proc isAnyEffectValid(self: BeaconContainerManagerModel): bool {.impl: "beaconcontainermanagermodel_isAnyEffectValid".} =
  let beacon = self.getBlockEntity()
  if beacon == nil:
    return false
  if not beacon.isEffectAvailable(self.selectedPrimaryEffect):
    self.selectedPrimaryEffect = 0
  if not beacon.isSecondaryAvailable():
    self.selectedSecondaryEffect = 0
  self.selectedPrimaryEffect != 0 or self.selectedSecondaryEffect != 0
