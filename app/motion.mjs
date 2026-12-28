export const defaultFps = 60

export function readFps(text) {
    const fps = JSON.parse(text)?.fps ?? defaultFps
    if (!Number.isInteger(fps) || fps < 30 || fps > 240) throw new Error("fps must be a whole number from 30 to 240")
    return fps
}

export function linear(t) { return t }
export function inCubic(t) { return t ** 3 }
export function outCubic(t) { return 1 - (1 - t) ** 3 }
export function inOutCubic(t) { return t < 0.5 ? 4 * t ** 3 : 1 - 4 * (1 - t) ** 3 }
export function outElastic(t) { return 1 + 2 ** (-10 * t) * Math.sin((t - 0.075) * 2 * Math.PI / 0.3) }
