#!/usr/bin/env node
import assert from "node:assert/strict"
import { add, doneItems, moveToTop, openItems, parse, putBack, remove, serialize, toggle } from "../app/todo.mjs"

const texts = items => items.map(item => item.text)

let items = add([], "  buy\nmilk ", "2026-12-27")
assert.equal(serialize(items), "2026-12-27 buy milk\n")
assert.equal(add(items, " \n ", "2026-12-27"), items)

items = add(add(items, "x marks the spot", "2026-12-27"), "2026-01-01 party", "2026-12-27")
assert.deepEqual(texts(parse(serialize(items))), ["buy milk", "x marks the spot", "2026-01-01 party"])
assert.equal(openItems(parse(serialize(items))).length, 3)

const [milk, spot, party] = items
let ticked = toggle(items, milk.id, "2026-12-28")
assert.match(serialize(ticked), /^x 2026-12-28 2026-12-27 buy milk$/m)
assert.equal(ticked[1], spot)
assert.equal(serialize(toggle(ticked, milk.id, "2026-12-29")), serialize(items))
assert.equal(serialize(toggle(items, -1, "2026-12-28")), serialize(items))

ticked = toggle(toggle(ticked, party.id, "2026-12-30"), spot.id, "2026-12-28")
assert.deepEqual(texts(doneItems(ticked)), ["2026-01-01 party", "x marks the spot", "buy milk"])
assert.deepEqual(texts(moveToTop(items, party.id)), ["2026-01-01 party", "buy milk", "x marks the spot"])
assert.equal(moveToTop(items, -1).length, 3)

const timed = add([], "timed", "2026-12-27T21:05")
assert.equal(serialize(timed), "2026-12-27T21:05 timed\n")
const finished = toggle(timed, timed[0].id, "2026-12-28T08:30")
assert.equal(serialize(finished), "x 2026-12-28T08:30 2026-12-27T21:05 timed\n")
assert.deepEqual(parse(serialize(finished)).map(({ done, created, text }) => [done, created, text]), [["2026-12-28T08:30", "2026-12-27T21:05", "timed"]])
const undated = parse("no date\n")
assert.equal(serialize(toggle(undated, undated[0].id, "2026-12-28T08:30")), "x 2026-12-28T08:30 no date\n")

const without = remove(items, spot.id)
assert.deepEqual(texts(without), ["buy milk", "2026-01-01 party"])
assert.deepEqual(putBack(without, spot, 1), items)
assert.deepEqual(putBack([], spot, 1), [spot])

const byHand = "call mum\nx old thing\n"
assert.equal(serialize(parse(byHand)), byHand)
assert.deepEqual(texts(openItems(parse(byHand))), ["call mum"])
console.log("sticky note: ok")
