import api

proc constructLocal(self: var ThreadLocal[BiomeSource], factory: proc (): BiomeSource {.closure, raises: [].}) {.impl: "threadlocal_constructLocal".} =
  construct[BiomeSource](self, factory)

proc destruct(self: var ThreadLocal[BiomeSource]) {.impl: "threadlocal_destruct".} =
  destruct[BiomeSource](self)

proc assign(self: var ThreadLocal[BiomeSource], other: var ThreadLocal[BiomeSource]) {.impl: "threadlocal_assign".} =
  assign[BiomeSource](self, other)

proc getLocal(self: var ThreadLocal[BiomeSource]): BiomeSource {.impl: "threadlocal_getLocal".} =
  getLocal[BiomeSource](self)

proc constructLocal(self: var ThreadLocal[ref HellRandomLevelSourceLocal], factory: proc (): ref HellRandomLevelSourceLocal {.closure, raises: [].}) {.impl: "threadlocal_constructLocalV2".} =
  construct[ref HellRandomLevelSourceLocal](self, factory)

proc destruct(self: var ThreadLocal[ref HellRandomLevelSourceLocal]) {.impl: "threadlocal_destructV2".} =
  destruct[ref HellRandomLevelSourceLocal](self)

proc getLocal(self: var ThreadLocal[ref HellRandomLevelSourceLocal]): ref HellRandomLevelSourceLocal {.impl: "threadlocal_getLocalV2".} =
  getLocal[ref HellRandomLevelSourceLocal](self)

proc constructLocal(self: var ThreadLocal[ref RandomLevelSourceLocal], factory: proc (): ref RandomLevelSourceLocal {.closure, raises: [].}) {.impl: "threadlocal_constructLocalV3".} =
  construct[ref RandomLevelSourceLocal](self, factory)

proc destruct(self: var ThreadLocal[ref RandomLevelSourceLocal]) {.impl: "threadlocal_destructV3".} =
  destruct[ref RandomLevelSourceLocal](self)

proc getLocal(self: var ThreadLocal[ref RandomLevelSourceLocal]): ref RandomLevelSourceLocal {.impl: "threadlocal_getLocalV3".} =
  getLocal[ref RandomLevelSourceLocal](self)

proc constructLocal(self: var ThreadLocal[ref TheEndRandomLevelSourceLocal], factory: proc (): ref TheEndRandomLevelSourceLocal {.closure, raises: [].}) {.impl: "threadlocal_constructLocalV4".} =
  construct[ref TheEndRandomLevelSourceLocal](self, factory)

proc destruct(self: var ThreadLocal[ref TheEndRandomLevelSourceLocal]) {.impl: "threadlocal_destructV4".} =
  destruct[ref TheEndRandomLevelSourceLocal](self)

proc getLocal(self: var ThreadLocal[ref TheEndRandomLevelSourceLocal]): ref TheEndRandomLevelSourceLocal {.impl: "threadlocal_getLocalV4".} =
  getLocal[ref TheEndRandomLevelSourceLocal](self)

proc constructLocal(self: var ThreadLocal[ref PerfTimer], factory: proc (): ref PerfTimer {.closure, raises: [].}) {.impl: "threadlocal_constructLocalV5".} =
  construct[ref PerfTimer](self, factory)

proc destruct(self: var ThreadLocal[ref PerfTimer]) {.impl: "threadlocal_destructV5".} =
  destruct[ref PerfTimer](self)

proc getLocal(self: var ThreadLocal[ref PerfTimer]): ref PerfTimer {.impl: "threadlocal_getLocalV5".} =
  getLocal[ref PerfTimer](self)

proc constructLocal(self: var ThreadLocal[VisibilityExtimator], factory: proc (): VisibilityExtimator {.closure, raises: [].}) {.impl: "threadlocal_constructLocalV6".} =
  construct[VisibilityExtimator](self, factory)

proc destruct(self: var ThreadLocal[VisibilityExtimator]) {.impl: "threadlocal_destructV6".} =
  destruct[VisibilityExtimator](self)

proc getLocal(self: var ThreadLocal[VisibilityExtimator]): VisibilityExtimator {.impl: "threadlocal_getLocalV6".} =
  getLocal[VisibilityExtimator](self)

proc constructLocal(self: var ThreadLocal[ref array[10, BlockQueue]], factory: proc (): ref array[10, BlockQueue] {.closure, raises: [].}) {.impl: "threadlocal_constructLocalV7".} =
  construct[ref array[10, BlockQueue]](self, factory)

proc destruct(self: var ThreadLocal[ref array[10, BlockQueue]]) {.impl: "threadlocal_destructV7".} =
  destruct[ref array[10, BlockQueue]](self)

proc getLocal(self: var ThreadLocal[ref array[10, BlockQueue]]): ref array[10, BlockQueue] {.impl: "threadlocal_getLocalV7".} =
  getLocal[ref array[10, BlockQueue]](self)

proc constructLocal(self: var ThreadLocal[ref string], factory: proc (): ref string {.closure, raises: [].}) {.impl: "threadlocal_constructLocalV8".} =
  construct[ref string](self, factory)

proc destruct(self: var ThreadLocal[ref string]) {.impl: "threadlocal_destructV8".} =
  destruct[ref string](self)

proc getLocal(self: var ThreadLocal[ref string]): ref string {.impl: "threadlocal_getLocalV8".} =
  getLocal[ref string](self)

proc constructLocal(self: var ThreadLocal[ref LeveldbWriteBatch], factory: proc (): ref LeveldbWriteBatch {.closure, raises: [].}) {.impl: "threadlocal_constructLocalV9".} =
  construct[ref LeveldbWriteBatch](self, factory)

proc destruct(self: var ThreadLocal[ref LeveldbWriteBatch]) {.impl: "threadlocal_destructV9".} =
  destruct[ref LeveldbWriteBatch](self)

proc getLocal(self: var ThreadLocal[ref LeveldbWriteBatch]): ref LeveldbWriteBatch {.impl: "threadlocal_getLocalV9".} =
  getLocal[ref LeveldbWriteBatch](self)
