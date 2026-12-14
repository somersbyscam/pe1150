import api

proc construct(self: var TransformationComponent, entity: Entity) {.impl: "transformationcomponent_construct".} =
  self.entity = entity
  self.unk4 = 0

proc initFromDefinition(T: typedesc[TransformationComponent]) {.impl: "transformationcomponent_initFromDefinition".} = discard

proc truncf(f: float32): int32 {.inline.} =
  if f != f or f >= 2147483648.0'f32 or f < -2147483648.0'f32: low(int32) else: ftoi(f)

proc rand01(rng: var Random): float32 {.inline.} =
  float32(float64(rng.genrand_int32()) * 2.3283064365386963e-10)

proc playSounds(self: var TransformationComponent, sounds: seq[LevelSoundEvent]) =
  for sound in sounds:
    let level = self.entity.getLevel()
    let region = self.entity.getRegion()
    let pos = self.entity.getAttachPos(EntityLocation(1))
    level.broadcastSoundEvent(region, sound, pos, -1, EntityType(1), false, false)

proc reloadComponent(self: var TransformationComponent) {.impl: "transformationcomponent_reloadComponent".} =
  let desc = self.entity.description
  self.playSounds(desc.transformation.beginTransformSound)
  self.unk4 = desc.transformation.delayTicks
  self.transformIfAble()

proc transformIfAble(self: var TransformationComponent) {.impl: "transformationcomponent_transformIfAble".} =
  if self.unk4 >= 1:
    return
  let desc = self.entity.description
  if self.entity.isRemoved():
    return
  let level = self.entity.getLevel()
  let created = EntityFactory.createTransformedEntity(
    initEntityDefinitionIdentifier(desc.transformation.into), self.entity)
  if created == nil:
    return
  let added = level.addEntity(self.entity.getRegion(), created)
  if added != nil:
    added.setPersistent()
  self.playSounds(desc.transformation.transformationSound)
  if self.entity.isLeashed():

    if added.hasComponent("minecraft:leashable"):
      let holder = level.fetchEntity(self.entity.getLeashHolder(), false)
      added.setLeashHolder(self.entity.getLeashHolder())
      var params: VariantParameterList
      added.initParams(params)
      params.setParameter("other", holder)
      discard added.description[].executeTrigger(added, added.description.leashable.onLeash, params)

proc addAdditionalSaveData(self: var TransformationComponent, tag: CompoundTag) {.impl: "transformationcomponent_addAdditionalSaveData".} = discard

proc readAdditionalSaveData(self: var TransformationComponent, tag: CompoundTag) {.impl: "transformationcomponent_readAdditionalSaveData".} = discard

proc tick(self: var TransformationComponent) {.impl: "transformationcomponent_tick".} =
  let desc = self.entity.description
  let assist = desc.transformation.blockAssistChance
  var step = 1'i32
  if not (rand01(self.entity.random) >= assist):
    let py = self.entity.pos.y
    let pz = self.entity.pos.z
    let radius = desc.transformation.blockRadius
    let maxBlocks = desc.transformation.blockMax
    let chance = desc.transformation.blockChance
    let cx = truncf(self.entity.pos.x)
    let region = self.entity.getRegion()
    let xEnd = radius +% cx
    var x = cx -% radius
    if x < xEnd and maxBlocks > 0:
      let cy = truncf(py)
      let yEnd = radius +% cy
      let yStart = cy -% radius
      let cz = truncf(pz)
      let zStart = cz -% radius
      let zEnd = radius +% cz
      var found = 0'i32
      while true:
        if found < maxBlocks and yStart < yEnd and zStart < zEnd:
          var y = yStart
          while true:
            if found < maxBlocks:
              var z = zStart
              while true:
                let blk = region.getBlock(BlockPos(x: x, y: y, z: z))
                for name in desc.transformation.blockTypes:
                  if blk.isType(Block.lookupByName(name, true)):
                    if not (rand01(self.entity.random) >= chance):
                      step = step +% 1
                    found = found + 1
                    break
                z = z +% 1
                if not (z < zEnd and found < maxBlocks):
                  break
            y = y +% 1
            if not (y < yEnd and found < maxBlocks):
              break
        x = x +% 1
        if not (x < xEnd and found < maxBlocks):
          break
  self.unk4 = self.unk4 -% step
  self.transformIfAble()
