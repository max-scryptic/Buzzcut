/*
 * The Buzzcut mark: a bee whose striped body is an audio waveform. Drawn on a
 * 420 x 350 canvas. The Mac app draws the same shapes in plugin/Shared/Bee.swift,
 * so change both together.
 */
export const BEE_VIEWBOX = "60 58 420 350"
export const BEE_WINGS = [
  { cx: 190, cy: 150, rx: 42, ry: 76, rotate: -32 },
  { cx: 272, cy: 140, rx: 42, ry: 80, rotate: 12 },
]
export const BEE_BARS = [
  { x: 66, height: 64 },
  { x: 120, height: 136 },
  { x: 174, height: 190 },
  { x: 228, height: 206 },
  { x: 282, height: 190 },
  { x: 336, height: 136 },
]
export const BEE_ANTENNAE = "M412 250Q408 206 432 184M438 248Q444 210 474 200"
