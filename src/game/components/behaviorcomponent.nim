import api

proc construct(self: var BehaviorComponent, entity: Entity) {.impl: "behaviorcomponent_construct".} =
  self.entity = entity
  construct(self.treeDefinition)
  self.root = nil
  self.behaviorData = BehaviorData()

proc initFromDefinition(self: var BehaviorComponent) {.impl: "behaviorcomponent_initFromDefinition".} =
  let descriptor = self.entity.description
  let group = self.entity.getLevel().getBehaviorTreeGroup()
  var found = group[].tryGetDefinition(descriptor.behaviorTree.unk4)
  discard assign(self.treeDefinition, found)
  destruct(found)
  self.root = nil
  if self.treeDefinition.def != nil:
    self.runTree(self.treeDefinition)
  let entity = self.entity
  if entity.hasType(EntityType(0x100)):
    let mob = cast[Mob](entity)
    let range = mob.getMutableAttribute(SharedAttributes.FOLLOW_RANGE)
    range.setRange(16.0'f32, 256.0'f32, 2048.0'f32)
    mob.getMutableAttribute(SharedAttributes.FOLLOW_RANGE).resetToDefaultValue()

proc runTree(self: var BehaviorComponent, tree: var BehaviorTreeDefinitionPtr) {.impl: "behaviorcomponent_runTree".} =
  let rootDef = tree.def.getRoot()
  let factory = self.entity.getLevel().getBehaviorFactory()
  self.root = rootDef.createNode(factory, nil, addr self.behaviorData)
  if self.root != nil:
    self.root.setComponent(addr self)
  discard assign2(self.treeDefinition, tree)

proc getEntity(self: var BehaviorComponent): Entity {.impl: "behaviorcomponent_getEntity".} = self.entity

proc reset(self: var BehaviorComponent) {.impl: "behaviorcomponent_reset".} =
  self.root = nil
  self.runTree(self.treeDefinition)

proc tick(self: var BehaviorComponent) {.impl: "behaviorcomponent_tick".} =
  if self.root != nil:
    if int32(self.root.tick()) != 1:
      self.root = nil

proc getBehaviorData(self: var BehaviorComponent): ptr BehaviorData {.impl: "behaviorcomponent_getBehaviorData".} = addr self.behaviorData
