let nextId = 0

export function parse(text) {
    return text.split("\n").map(line => line.trim()).filter(line => line !== "").map(line => {
        const [, x, done, created, words] = /^(?:(x) (?:(\d{4}-\d\d-\d\d(?:T\d\d:\d\d)?) )?)?(?:(\d{4}-\d\d-\d\d(?:T\d\d:\d\d)?) )?(.*)$/.exec(line)
        return { id: nextId++, isDone: x === "x", done: done ?? "", created: created ?? "", text: words }
    })
}

export function serialize(items) {
    return items.map(item => [item.isDone ? "x" : "", item.isDone ? item.done : "", item.created, item.text]
        .filter(part => part !== "").join(" ") + "\n").join("")
}

export function add(items, text, now) {
    const words = text.replace(/\s+/g, " ").trim()
    if (words === "") return items
    return [...items, { id: nextId++, isDone: false, done: "", created: now, text: words }]
}

export function toggle(items, id, now) {
    return items.map(item => item.id !== id ? item
        : { id, isDone: !item.isDone, done: item.isDone ? "" : now, created: item.created, text: item.text })
}

export function moveToTop(items, id) {
    return [...items.filter(item => item.id === id), ...items.filter(item => item.id !== id)]
}

export function remove(items, id) {
    return items.filter(item => item.id !== id)
}

export function putBack(items, item, index) {
    return [...items.slice(0, index), item, ...items.slice(index)]
}

export function openItems(items) {
    return items.filter(item => !item.isDone)
}

export function doneItems(items) {
    return items.filter(item => item.isDone).reverse().sort((a, b) => b.done.localeCompare(a.done))
}
