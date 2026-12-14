import api

proc destruct(self: var Motive) {.impl: "motive_destruct".} =
  self.name = ""

proc getAllMotivesAsList(T: typedesc[Motive]): seq[ptr Motive] {.impl: "motive_getAllMotivesAsList".} =
  @[addr Motive.mKebab,
    addr Motive.mAztec,
    addr Motive.mAztec2,
    addr Motive.mAlban,
    addr Motive.mBomb,
    addr Motive.mPlant,
    addr Motive.mWasteland,
    addr Motive.mPool,
    addr Motive.mCourbet,
    addr Motive.mSea,
    addr Motive.mSunset,
    addr Motive.mCreebet,
    addr Motive.mWanderer,
    addr Motive.mGraham,
    addr Motive.mMatch,
    addr Motive.mBust,
    addr Motive.mStage,
    addr Motive.mVoid,
    addr Motive.mSkullAndRoses,
    addr Motive.mWither,
    addr Motive.mFighters,
    addr Motive.mPointer,
    addr Motive.mPigscene,
    addr Motive.mBurningSkull,
    addr Motive.mSkeleton,
    addr Motive.mDonkeyKong,
    addr Motive.mEarth,
    addr Motive.mWind,
    addr Motive.mFire,
    addr Motive.mWater]

proc getMotiveByName(T: typedesc[Motive], name: string): ptr Motive {.impl: "motive_getMotiveByName".} =
  let all = Motive.getAllMotivesAsList()
  for m in all:
    if m.name == name:
      return m
  addr Motive.mKebab

proc construct(self: var Motive, name: string, width: int32, height: int32, uo: int32, vo: int32, isPublic: bool) {.impl: "motive_construct".} =
  self.name = name
  self.width = width
  self.height = height
  self.uo = uo
  self.vo = vo
  self.publicFlag = isPublic

proc getDefaultImage(T: typedesc[Motive]): ptr Motive {.impl: "motive_getDefaultImage".} =
  addr Motive.mKebab

proc getName(self: Motive): string {.impl: "motive_getName".} = self.name

proc getWidth(self: Motive): int32 {.impl: "motive_getWidth".} = self.width

proc getHeight(self: Motive): int32 {.impl: "motive_getHeight".} = self.height

proc getUo(self: Motive): int32 {.impl: "motive_getUo".} = self.uo

proc getVo(self: Motive): int32 {.impl: "motive_getVo".} = self.vo

proc isPublic(self: Motive): bool {.impl: "motive_isPublic".} =
  self.publicFlag
