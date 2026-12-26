// SPDX-License-Identifier: GPL-3.0-or-later
// Synthetic 12-second Matroska clip. No downloads or third-party encoders.
const fs = require("node:fs");
const hex = s => Buffer.from(s, "hex");
const uint = n => hex(n.toString(16).replace(/^(?=(?:..)*.$)/, "0"));
function element(id, ...parts) {
    const data = Buffer.concat(parts.map(p => typeof p === "number" ? uint(p) : Buffer.from(p)));
    const size = Buffer.alloc(4);
    size.writeUInt32BE(0x10000000 + data.length);
    return Buffer.concat([hex(id), size, data]);
}
const e = element;
const header = e("1a45dfa3", e("4282", "matroska"), e("4287", 4), e("4285", 2));
const duration = Buffer.alloc(8);
duration.writeDoubleBE(12000);
const info = e("1549a966", e("2ad7b1", 1000000), e("4489", duration),
    e("4d80", "fixture"), e("5741", "fixture"));
function track(id, type, codec, ...extra) {
    return e("ae", e("d7", id), e("73c5", id), e("83", type), e("86", codec), ...extra);
}
const bitmap = Buffer.alloc(40);
bitmap.writeUInt32LE(40);
bitmap.writeUInt32LE(64, 4);
bitmap.writeUInt32LE(48, 8);
bitmap.writeUInt16LE(1, 12);
bitmap.writeUInt16LE(12, 14);
bitmap.write("I420", 16);
bitmap.writeUInt32LE(64 * 48 * 1.5, 20);
const audio = [32000, 44100, 48000].map((rate, i) => {
    const hz = Buffer.alloc(4);
    hz.writeFloatBE(rate);
    const samples = Buffer.alloc(rate / 10 * 2);
    for (let j = 0; j < rate / 10; j++)
        samples.writeInt16LE(Math.round(700 * Math.sin(2 * Math.PI * (400 + i * 200) * j / rate)), j * 2);
    return {samples, entry: track(i + 2, 2, "A_PCM/INT/LIT",
        e("e1", e("b5", hz), e("9f", 1), e("6264", 16)))};
});
const tracks = e("1654ae6b", track(1, 1, "V_MS/VFW/FOURCC", e("63a2", bitmap),
    e("23e383", 100000000), e("e0", e("b0", 64), e("ba", 48))),
    ...audio.map(a => a.entry), track(5, 17, "S_TEXT/UTF8"),
    track(6, 1, "V_MS/VFW/FOURCC", e("63a2", bitmap), e("88", 0),
        e("23e383", 100000000), e("e0", e("b0", 64), e("ba", 48))));
const clusters = [];
for (let sec = 0; sec < 12; sec++) {
    const blocks = [];
    for (let i = 0; i < 10; i++) {
        const block = (id, data) => e("a3", [128 + id, i * 100 >> 8, i * 100 & 255, 128], data);
        blocks.push(block(1, Buffer.alloc(64 * 48 * 1.5, sec * 10 + i)));
        blocks.push(block(6, Buffer.alloc(64 * 48 * 1.5, 180)));
        audio.forEach((a, j) => blocks.push(block(2 + j, a.samples)));
        if (!i) blocks.push(block(5, "Subtitle"));
    }
    clusters.push(e("1f43b675", e("e7", sec * 1000), ...blocks));
}
fs.writeFileSync(process.argv[2], Buffer.concat([header, e("18538067", info, tracks, ...clusters)]));
