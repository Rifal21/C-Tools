package id.fkstudio.ctool

import android.graphics.Bitmap
import java.io.OutputStream

/** 24-bit BMP, written row by row. Android has no encoder for it. */
object BmpEncoder {
    fun write(bitmap: Bitmap, out: OutputStream) {
        val w = bitmap.width
        val h = bitmap.height
        val stride = (w * 3 + 3) / 4 * 4
        val image = stride * h
        fun le(v: Int, bytes: Int) { for (i in 0 until bytes) out.write(v shr (8 * i) and 0xff) }
        out.write('B'.code); out.write('M'.code)
        le(54 + image, 4); le(0, 4); le(54, 4)
        le(40, 4); le(w, 4); le(h, 4); le(1, 2); le(24, 2); le(0, 4); le(image, 4)
        le(2835, 4); le(2835, 4); le(0, 4); le(0, 4)
        val row = IntArray(w)
        val bytes = ByteArray(stride)
        for (y in h - 1 downTo 0) {
            bitmap.getPixels(row, 0, w, 0, y, w, 1)
            for (x in 0 until w) {
                val p = row[x]
                bytes[x * 3] = p.toByte()
                bytes[x * 3 + 1] = (p shr 8).toByte()
                bytes[x * 3 + 2] = (p shr 16).toByte()
            }
            out.write(bytes)
        }
    }
}

/** Single-frame GIF with an adaptive palette (median cut) and Floyd-Steinberg dithering. */
object GifEncoder {
    private class Box(val colors: MutableList<Int>, val counts: IntArray) {
        val weight = colors.sumOf { counts[it].toLong() }
        private fun range(shift: Int): Int {
            var lo = 31
            var hi = 0
            for (c in colors) { val v = c shr shift and 31; if (v < lo) lo = v; if (v > hi) hi = v }
            return hi - lo
        }
        val axis = listOf(10, 5, 0).maxByOrNull { range(it) }!!
        val spread = range(axis)
        fun split(): Pair<Box, Box> {
            colors.sortBy { it shr axis and 31 }
            var seen = 0L
            var cut = 1
            for (i in 0 until colors.size - 1) {
                seen += counts[colors[i]]
                cut = i + 1
                if (seen * 2 >= weight) break
            }
            return Box(colors.subList(0, cut).toMutableList(), counts) to
                Box(colors.subList(cut, colors.size).toMutableList(), counts)
        }
        fun average(): Int {
            var r = 0L; var g = 0L; var b = 0L
            for (c in colors) {
                val n = counts[c]
                r += (c shr 10 and 31) * n; g += (c shr 5 and 31) * n; b += (c and 31) * n
            }
            fun up(v: Long) = ((v * 255) / (31 * weight)).toInt().coerceIn(0, 255)
            return up(r) shl 16 or (up(g) shl 8) or up(b)
        }
    }

    fun write(bitmap: Bitmap, out: OutputStream) {
        val w = bitmap.width
        val h = bitmap.height
        val row = IntArray(w)
        val counts = IntArray(32768)
        var transparent = false
        for (y in 0 until h) {
            bitmap.getPixels(row, 0, w, 0, y, w, 1)
            for (p in row) {
                if (p ushr 24 < 128) { transparent = true; continue }
                counts[(p shr 19 and 31 shl 10) or (p shr 11 and 31 shl 5) or (p shr 3 and 31)]++
            }
        }
        val used = (0 until 32768).filter { counts[it] > 0 }.toMutableList()
        val boxes = ArrayList<Box>()
        if (used.isNotEmpty()) boxes.add(Box(used, counts))
        while (boxes.size < 255) {
            val widest = boxes.filter { it.colors.size > 1 }.maxByOrNull { it.weight * it.spread } ?: break
            boxes.remove(widest)
            val (a, b) = widest.split()
            boxes.add(a); boxes.add(b)
        }
        val palette = IntArray(256)
        boxes.forEachIndexed { i, b -> palette[i] = b.average() }
        val size = boxes.size
        val clear = 255

        out.write("GIF89a".toByteArray())
        fun short(v: Int) { out.write(v and 0xff); out.write(v shr 8 and 0xff) }
        short(w); short(h)
        out.write(0xf7); out.write(0); out.write(0)
        for (c in palette) { out.write(c shr 16); out.write(c shr 8 and 0xff); out.write(c and 0xff) }
        if (transparent) {
            out.write(byteArrayOf(0x21, 0xf9.toByte(), 4, 1, 0, 0, clear.toByte(), 0))
        }
        out.write(0x2c); short(0); short(0); short(w); short(h); out.write(0)

        val lookup = ShortArray(32768) { -1 }
        fun nearest(r: Int, g: Int, b: Int): Int {
            val key = (r shr 3 shl 10) or (g shr 3 shl 5) or (b shr 3)
            val known = lookup[key].toInt()
            if (known >= 0) return known
            var best = 0
            var distance = Int.MAX_VALUE
            for (i in 0 until size) {
                val c = palette[i]
                val dr = r - (c shr 16 and 255); val dg = g - (c shr 8 and 255); val db = b - (c and 255)
                val d = dr * dr * 3 + dg * dg * 6 + db * db
                if (d < distance) { distance = d; best = i }
            }
            lookup[key] = best.toShort()
            return best
        }

        val lzw = Lzw(out)
        var now = IntArray((w + 2) * 3)
        var next = IntArray((w + 2) * 3)
        for (y in 0 until h) {
            bitmap.getPixels(row, 0, w, 0, y, w, 1)
            for (x in 0 until w) {
                val p = row[x]
                if (p ushr 24 < 128) { lzw.add(clear); continue }
                val o = (x + 1) * 3
                val r = ((p shr 16 and 255) + now[o] / 16).coerceIn(0, 255)
                val g = ((p shr 8 and 255) + now[o + 1] / 16).coerceIn(0, 255)
                val b = ((p and 255) + now[o + 2] / 16).coerceIn(0, 255)
                val i = nearest(r, g, b)
                lzw.add(i)
                val c = palette[i]
                val e0 = r - (c shr 16 and 255); val e1 = g - (c shr 8 and 255); val e2 = b - (c and 255)
                now[o + 3] += e0 * 7; now[o + 4] += e1 * 7; now[o + 5] += e2 * 7
                next[o - 3] += e0 * 3; next[o - 2] += e1 * 3; next[o - 1] += e2 * 3
                next[o] += e0 * 5; next[o + 1] += e1 * 5; next[o + 2] += e2 * 5
                next[o + 3] += e0; next[o + 4] += e1; next[o + 5] += e2
            }
            val spare = now; now = next; next = spare
            next.fill(0)
        }
        lzw.finish()
        out.write(0x3b)
    }

    private class Lzw(private val out: OutputStream) {
        private val table = HashMap<Int, Int>(8192)
        private var prefix = -1
        private var next = 258
        private var bits = 9
        private var acc = 0
        private var held = 0
        private val block = ByteArray(255)
        private var fill = 0

        init { out.write(8); code(256) }

        fun add(k: Int) {
            if (prefix < 0) { prefix = k; return }
            val key = prefix shl 8 or k
            val known = table[key]
            if (known != null) { prefix = known; return }
            code(prefix)
            if (next < 4096) {
                if (next == 1 shl bits) bits++
                table[key] = next++
            } else {
                code(256)
                table.clear(); next = 258; bits = 9
            }
            prefix = k
        }

        fun finish() {
            if (prefix >= 0) code(prefix)
            if (next == 1 shl bits && bits < 12) bits++
            code(257)
            while (held > 0) { byte(acc and 255); acc = acc ushr 8; held -= 8 }
            if (fill > 0) { out.write(fill); out.write(block, 0, fill) }
            out.write(0)
        }

        private fun code(c: Int) {
            acc = acc or (c shl held)
            held += bits
            while (held >= 8) { byte(acc and 255); acc = acc ushr 8; held -= 8 }
        }

        private fun byte(b: Int) {
            block[fill++] = b.toByte()
            if (fill == 255) { out.write(255); out.write(block); fill = 0 }
        }
    }
}
