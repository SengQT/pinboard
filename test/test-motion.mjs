#!/usr/bin/env node
import assert from "node:assert/strict"
import { inCubic, inOutCubic, linear, outCubic, outElastic, readFps } from "../app/motion.mjs"

assert.equal(readFps('{ "fps": 144 }'), 144)
assert.equal(readFps("{}"), 60)
for (const bad of ["", "{", '{ "fps": 0 }', '{ "fps": -5 }', '{ "fps": 1000 }', '{ "fps": "144" }', '{ "fps": 59.5 }']) assert.throws(() => readFps(bad), bad)
for (const curve of [linear, inCubic, outCubic, inOutCubic, outElastic]) {
    assert.ok(Math.abs(curve(0)) < 0.001)
    assert.ok(Math.abs(curve(1) - 1) < 0.001)
}
assert.equal(inOutCubic(0.5), 0.5)
console.log("motion: ok")
