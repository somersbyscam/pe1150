import game/achievements/storage

{.push raises: [].}

const

  biomesNeeded* = 17
  biomeMutatedBase* = 0x80'i32

  monsterCategory* = 4'i32

  witherLegacyId* = 0x34'i32
  dragonLegacyId* = 0x35'i32

  endDimension* = 2'i32

func achStartButtonShown*(active, trial: bool): bool =
  active and not trial

func achPauseButtonShown*(active, xbl, trial: bool): bool =
  active and xbl and not trial

func biomeKey*(id: int32): string =
  $(if id >= biomeMutatedBase: id - biomeMutatedBase else: id)

func biomesEnough*(store: AchStore): bool =
  store.biomes.len >= biomesNeeded

{.pop.}
