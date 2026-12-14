import api

proc construct(self: DefaultMobSpawner, owner: MobSpawnerBlockEntity) {.impl: "defaultmobspawner_construct".} =
  construct(BaseMobSpawner(self), EntityType(1))
  self.owner = owner

proc destruct(self: DefaultMobSpawner) {.impl: "defaultmobspawner_destruct".} =
  BaseMobSpawner_destruct(self)

proc getPos(self: DefaultMobSpawner): BlockPos {.impl: "defaultmobspawner_getPos".} =
  self.owner.getPosition()
