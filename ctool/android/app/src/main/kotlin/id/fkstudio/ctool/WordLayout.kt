package id.fkstudio.ctool

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

enum class Align { LEFT, CENTER, RIGHT, BOTH }

class Run(var text: String, val style: TextStyle)

/** A tab position in points from the left edge of the column. */
class Tab(val at: Double, val right: Boolean = false, val dots: Boolean = false)

sealed class Block {
    var before = 0.0

    /** Only used at the end of a section, where the next one cannot hold the space itself. */
    var after = 0.0
}

class Para(val runs: MutableList<Run>) : Block() {
    var align = Align.LEFT
    var left = 0.0
    var right = 0.0
    var first = 0.0
    var leading = 0.0
    var tabs = listOf<Tab>()
    var outline = -1
    var border = false
    var borderColor = 0

    /** Colour behind the whole line, or -1. */
    var shade = -1

    /** What joining across a column or page break needs to know. */
    var lastFull = false
    var opens = true
    var floats = mutableListOf<Figure>()
    val text get() = runs.joinToString("") { it.text }
}

/** With a [color] it is a plain panel behind the text instead of a picture. */
class Figure(val page: Int, val box: Box, val color: Int = -1) : Block() {
    var align = Align.CENTER
    var left = 0.0
}

class Cell(val col: Int, val row: Int, val cols: Int, val rows: Int, val box: Box) {
    var blocks = listOf<Block>()
    var fill = -1
    var middle = false
    /** Left, top, right, bottom. */
    val edges = BooleanArray(4)
}

class Table(val widths: List<Double>, var heights: List<Double>, var cells: List<Cell>) : Block() {
    var left = 0.0
    var header = 0

    /** Space between a border and the text. */
    var pad = WordLayout.PAD
}

class Column(val box: Box, var blocks: MutableList<Block>) {
    /** Starts in the middle of a paragraph or table from the column before. */
    var joined = false

    /** The column before ended early, so this one must not move up into the space. */
    var forced = false
}

class Section(val page: Int, val columns: MutableList<Column>) {
    var newPage = false

    /** The same columns on the pages that follow. */
    val more = mutableListOf<Section>()
    val gap get() = if (columns.size < 2) 0.0 else columns.zipWithNext { a, b -> b.box.l - a.box.r }.average()
}

class Document(val w: Double, val h: Double, val area: Box, val sections: List<Section>, val header: List<Para>, val footer: List<Para>, val headerTop: Double, val footerBottom: Double, val firstPage: Int)

class Line(val glyphs: List<Glyph>) {
    var rule: Rule? = null
    var shade = -1
    /** The size most of its letters have. */
    val size = glyphs.filter { !it.blank }.groupingBy { it.style.size }.eachCount().maxBy { it.value }.key
    val x0 = glyphs.first { !it.blank }.x0
    val x1 = glyphs.last { !it.blank }.x1
    val base = glyphs.filter { !it.blank && it.style.shift == 0 }.map { it.base }.ifEmpty { listOf(glyphs.first { !it.blank }.base) }.let { it.sorted()[it.size / 2] }
    val box get() = Box(x0, base - size * 0.9, x1, base + size * 0.24)
    val text = glyphs.joinToString("") { it.text }.trim()
    val bold = glyphs.filter { !it.blank }.let { g -> g.count { it.style.bold } > g.size * 0.9 }
}

/**
 * Works out how a page was written: columns, paragraphs, tables and pictures. A PDF only says where
 * each letter sits, so everything here is judged from distances, always relative to the letter size.
 */
class WordLayout(private val pages: List<PageContent>) {
    private class Item(val box: Box, val line: Line? = null, val table: Grid? = null, val figure: Box? = null)
    private class Grid(val xs: List<Double>, val ys: List<Double>, val rules: List<Rule>) {
        val box = Box(xs.first(), ys.first(), xs.last(), ys.last())
    }

    /** The ruled tables of a page, as the x and y of their lines; for PDF to Excel. */
    fun tableGrids(page: PageContent): List<Pair<List<Double>, List<Double>>> = grids(page).map { it.xs to it.ys }

    /** Letters gathered into lines, left to right; for PDF to Excel. */
    fun textLines(glyphs: List<Glyph>): List<Line> = lines(glyphs)

    /** The usual distance between lines, by letter size in half points. */
    private val leadings = HashMap<Int, Double>()

    private fun measure(items: List<List<Item>>) {
        val seen = HashMap<Int, MutableList<Double>>()
        for (page in items) {
            val lines = page.mapNotNull { it.line }
            for (a in lines) {
                val b = lines.filter { it.base > a.base + a.size * 0.5 && it.x0 < a.x1 && it.x1 > a.x0 }.minByOrNull { it.base } ?: continue
                if (abs(a.size - b.size) < 0.6 && b.base - a.base < a.size * 3) seen.getOrPut((a.size * 2).roundToInt()) { mutableListOf() } += b.base - a.base
            }
        }
        for ((size, gaps) in seen) {
            val mode = gaps.groupingBy { (it * 2).roundToInt() }.eachCount().maxByOrNull { it.value }!!
            if (mode.value >= 2) leadings[size] = gaps.filter { abs(it - mode.key / 2.0) < 0.5 }.average()
        }
    }

    fun build(progress: (Double) -> Unit = {}): Document {
        val w = pages.maxOf { it.w }
        val h = pages.maxOf { it.h }
        val edges = Edges(pages)
        val sections = mutableListOf<Section>()
        val items = pages.mapIndexed { i, page ->
            progress(0.5 * i / pages.size)
            edges.strip(i)
            items(page)
        }
        measure(items)
        val all = items.flatten().map { it.box }.ifEmpty { listOf(Box(72.0, 72.0, w - 72, h - 72)) }
        // One odd line reaching into the margin should not move the margins of the whole document.
        fun edge(values: List<Double>, share: Double) = values.sorted()[((values.size - 1) * share).roundToInt()]
        val area = Box(
            min(edge(all.map { it.l }, 0.02), w * 0.4), min(edge(items.filter { it.isNotEmpty() }.map { p -> p.minOf { it.box.t } }.ifEmpty { listOf(72.0) }, 0.1), h * 0.4),
            max(edge(all.map { it.r }, 0.98), w * 0.6), max(all.maxOf { it.b }, h * 0.6),
        )
        val drafts = items.mapIndexed { i, list -> mutableListOf<Draft>().also { split(i, list, area, it) } }
        align(drafts.flatten())
        drafts.forEachIndexed { i, list ->
            progress(0.5 + 0.5 * i / pages.size)
            val from = sections.size
            list.mapTo(sections) { d -> Section(i, d.columns.map { (inside, box) -> column(i, inside, box) }.toMutableList()) }
            if (i > 0 && sections.size > from) sections[from].newPage = true
            // Columns side by side may start at different heights.
            for (s in sections.drop(from)) for (c in s.columns) {
                val drop = c.box.t - s.columns.minOf { it.box.t }
                if (s.columns.size > 1 && drop > 3) c.blocks.firstOrNull()?.before = drop
            }
            for (k in from + 1 until sections.size) {
                val end = sections[k - 1].columns.last().blocks.lastOrNull() ?: continue
                val top = sections[k].columns.minOf { it.box.t }
                end.after = max(0.0, top - sections[k - 1].columns.maxOf { it.box.b })
            }
        }
        for (s in sections.distinctBy { it.page }) for (f in backs[pages[s.page]].orEmpty()) {
            val host = s.columns.flatMap { it.blocks }.filterIsInstance<Para>().firstOrNull() ?: Para(mutableListOf()).also { s.columns[0].blocks.add(0, it) }
            host.floats += Figure(s.page, f.box, f.color)
        }
        joinPages(sections, area)
        outline(sections)
        return Document(w, h, area, sections, edges.header(area), edges.footer(area), edges.headerTop, edges.footerBottom, edges.firstNumber)
    }

    // Headers and footers: the same words at the same height on most pages, numbers aside.

    private inner class Edges(private val pages: List<PageContent>) {
        private val top = pages.map { p -> lines(p.glyphs.filter { it.base < p.h * 0.13 }) }
        private val bottom = pages.map { p -> lines(p.glyphs.filter { it.base > p.h * 0.88 }) }
        private var head = listOf<Line>()
        private var foot = listOf<Line>()
        private var headRule = false
        private val common = HashSet<String>()
        var headerTop = 36.0
        var footerBottom = 36.0
        var firstNumber = 1

        private fun key(l: Line, at: String) = "$at${l.text.replace(Regex("\\d+"), "#")}@${(l.base / 4).roundToInt()}"
        private fun keys(l: Line, at: String) = listOf(key(l, at), "$at${l.text.replace(Regex("\\d+"), "#")}@${(l.base / 4).roundToInt() + 1}")

        init {
            if (pages.size > 1) {
                val need = max(2, (pages.size * 0.5).roundToInt())
                for ((at, all) in listOf("t" to top, "b" to bottom)) {
                    val seen = HashMap<String, Int>()
                    all.forEach { page -> page.flatMap { keys(it, at) }.toSet().forEach { seen.merge(it, 1, Int::plus) } }
                    common += seen.filter { it.value >= need }.keys
                }
                head = top.firstOrNull { p -> p.any(::isHead) }.orEmpty().filter(::isHead)
                foot = bottom.firstOrNull { p -> p.any(::isFoot) }.orEmpty().filter(::isFoot)
                if (head.isNotEmpty()) headerTop = head.minOf { it.box.t }
                if (foot.isNotEmpty()) footerBottom = pages[0].h - foot.maxOf { it.box.b }
                val page = max(0, (if (foot.any { l -> l.text.any { it.isDigit() } }) bottom else top).indexOfFirst { p -> p.any { isHead(it) || isFoot(it) } })
                val number = (bottom[page].filter(::isFoot) + top[page].filter(::isHead)).firstNotNullOfOrNull { number(it.text, page) }
                if (number != null) firstNumber = max(0, number.first - page)
            }
        }

        private fun isHead(l: Line) = keys(l, "t").any { it in common }
        private fun isFoot(l: Line) = keys(l, "b").any { it in common }

        /** The number in [text] that counts up with the pages, and where it stands. */
        private fun number(text: String, page: Int): Pair<Int, IntRange>? {
            for (m in Regex("\\d{1,5}").findAll(text)) {
                val n = m.value.toInt()
                val other = (page + 1).takeIf { it < pages.size } ?: continue
                val shape = text.replace(Regex("\\d+"), "#")
                val index = Regex("\\d{1,5}").findAll(text).indexOfFirst { it.range == m.range }
                val twin = (top[other] + bottom[other]).firstOrNull { it.text.replace(Regex("\\d+"), "#") == shape } ?: continue
                if (Regex("\\d{1,5}").findAll(twin.text).elementAtOrNull(index)?.value?.toInt() == n + 1) return n to m.range
            }
            return null
        }

        fun strip(i: Int) {
            val page = pages[i]
            val gone = (top[i].filter(::isHead) + bottom[i].filter(::isFoot)).flatMap { it.glyphs }.toHashSet()
            if (gone.isEmpty()) return
            page.glyphs.removeAll(gone)
            val headEnd = top[i].filter(::isHead).maxOfOrNull { it.base } ?: -1.0
            val footStart = bottom[i].filter(::isFoot).minOfOrNull { it.box.t } ?: 1e9
            page.rules.removeAll { r ->
                val mine = r.flat && r.box.w > page.w * 0.3 && (r.box.b < headEnd + 14 && headEnd > 0 || r.box.t > footStart - 10)
                if (mine && r.box.t < page.h / 2) headRule = true
                mine
            }
            page.glyphs.removeAll { it.blank && (it.base < headEnd + 2 || it.base > footStart) }
        }

        fun header(area: Box) = paras(head, area, true)
        fun footer(area: Box) = paras(foot, area, false)

        private fun paras(lines: List<Line>, area: Box, top: Boolean): List<Para> {
            val out = rows(lines).map { row -> row(row, area).also { it.leading = 0.0 } }
            if (top && headRule) out.lastOrNull()?.border = true
            for (p in out) {
                val page = max(0, (if (top) this.top else bottom).indexOfFirst { it.any { l -> if (top) isHead(l) else isFoot(l) } })
                val found = number(p.text, page) ?: lines.firstNotNullOfOrNull { l -> number(l.text, page) } ?: continue
                for (r in p.runs) {
                    val at = Regex("(?<!\\d)${found.first}(?!\\d)").find(r.text) ?: continue
                    r.text = r.text.replaceRange(at.range, PAGE)
                    break
                }
            }
            return out
        }
    }

    // Letters to lines

    /** Letters on one line, with its measures kept up to date instead of worked out again and again. */
    private class Row(val glyphs: MutableList<Glyph>) {
        var size = 0.0
        var x0 = Double.MAX_VALUE
        var x1 = -Double.MAX_VALUE
        val base = glyphs.first { !it.blank }.base

        init {
            glyphs.forEach(::measure)
        }

        private fun measure(g: Glyph) {
            if (!g.blank && g.style.size > size) size = g.style.size
            if (g.x0 < x0) x0 = g.x0
            if (g.x1 > x1) x1 = g.x1
        }

        fun add(other: Row) {
            glyphs += other.glyphs
            other.glyphs.forEach(::measure)
        }
    }

    private fun lines(glyphs: List<Glyph>): List<Line> {
        val sorted = glyphs.sortedBy { it.order }
        val runs = mutableListOf<MutableList<Glyph>>()
        for (g in sorted) {
            val last = runs.lastOrNull()?.last()
            val size = g.style.size
            if (last != null && abs(g.base - last.base) < size * 0.08 && g.x0 - last.x1 in -0.5 * size..(if (last.blank || g.blank) 3.2 else 0.9) * size) runs.last() += g
            else runs += mutableListOf(g)
        }
        val solid = runs.filter { r -> r.any { !it.blank } }.map { Row(it) }
        // Big letters first, so small raised or lowered ones find a line to belong to.
        val rows = mutableListOf<Row>()
        val median = solid.map { it.size }.sorted().let { if (it.isEmpty()) 10.0 else it[it.size / 2] }
        for (run in solid.sortedWith(compareBy({ if (it.size < median * 0.9) 1 else 0 }, { it.glyphs.first().x0 }))) {
            val s = run.size
            val x0 = run.glyphs.first().x0
            val x1 = run.glyphs.last().x1
            var host: Row? = null
            var distance = Double.MAX_VALUE
            for (row in rows) {
                val d = abs(row.base - run.base)
                val rs = row.size
                if (d >= distance || d >= rs * 0.62) continue
                val near = x0 - row.x1 in -0.6 * rs..0.6 * rs || row.x0 - x1 in -0.6 * rs..0.6 * rs || x0 >= row.x0 - 1 && x1 <= row.x1 + 1
                // A raised or lowered letter has a place of its own; a small line under a big title does not.
                if (near && (d < rs * 0.12 || s < rs * 0.87 && row.glyphs.none { !it.blank && it.cx > x0 && it.cx < x1 })) {
                    host = row
                    distance = d
                }
            }
            if (host == null) rows += run else {
                val rs = host.size
                val d = host.base - run.base
                if (s < rs * 0.87 && abs(d) > rs * 0.1) for (g in run.glyphs) g.style = g.style.copy(shift = if (d > 0) 1 else -1, size = rs)
                host.add(run)
            }
        }
        return rows.map { row -> Line(row.glyphs.sortedBy { it.x0 }) }.sortedWith(compareBy({ it.base }, { it.x0 }))
    }

    /** Lines that share a baseline, left to right. */
    private fun rows(lines: List<Line>): List<List<Line>> {
        val out = mutableListOf<MutableList<Line>>()
        for (l in lines.sortedBy { it.base }) {
            val row = out.lastOrNull()
            if (row != null && abs(row.first().base - l.base) < max(l.size, row.first().size) * 0.25) row += l else out += mutableListOf(l)
        }
        return out.map { row -> row.sortedBy { it.x0 } }
    }

    // A page's lines, tables and pictures

    private fun items(page: PageContent): List<Item> {
        bullets(page)
        val grids = grids(page)
        val tables = grids.filter { g -> page.shapes.none { it.w > 6 && it.h > 6 && it.within(g.box.grow(2.0)) } }
        val panels = panels(page, tables)
        backs[page] = panels
        val figures = figures(page, tables, panels)
        val loose = page.glyphs.filter { g -> tables.none { it.box.grow(1.0).has(g.cx, g.cy) } && figures.none { it.grow(0.5).has(g.cx, g.cy) } }
        val lines = lines(loose)
        underline(page.rules.filter { r -> tables.none { t -> t.rules.any { r.box.within(it.box.grow(0.3)) } } }, page.glyphs)
        decorate(page, lines, tables, figures)
        return (lines.map { Item(it.box, line = it) } + tables.map { Item(it.box, table = it) } + figures.map { Item(it, figure = it) })
            .onEach { if (it.table != null) owner[it.table] = page }
    }

    private val owner = HashMap<Grid, PageContent>()
    private val backs = HashMap<PageContent, List<Fill>>()

    /** Browsers draw list bullets as little circles instead of writing them. */
    private fun bullets(page: PageContent) {
        val dots = page.shapes.filter { it.w in 1.5..9.0 && abs(it.w - it.h) < 1.2 } + page.fills.filter { it.box.w in 2.0..7.0 && abs(it.box.w - it.box.h) < 0.6 && it.color != WordReader.WHITE }.map { it.box }
        for (d in dots) {
            val near = page.glyphs.filter { !it.blank && it.cy - d.cy in -it.style.size * 0.3..it.style.size * 0.35 && it.x0 > d.r - 0.5 && it.x0 - d.r < it.style.size * 2.5 }.minByOrNull { it.x0 } ?: continue
            if (d.w > near.style.size * 0.7 || page.glyphs.any { !it.blank && abs(it.base - near.base) < 1 && it.x1 > d.l - near.style.size * 2 && it.x0 < d.l }) continue
            val em = near.style.size * 0.35
            page.glyphs += Glyph("\u2022", d.cx - em / 2, d.cx + em / 2, near.base, near.style.copy(bold = false, italic = false), near.order)
            page.shapes.remove(d)
            page.fills.removeAll { it.box == d }
        }
    }

    /** Plain coloured areas with text on them, such as the side of a CV. The text stays text. */
    private fun panels(page: PageContent, tables: List<Grid>) = page.fills.filter { f ->
        f.color != WordReader.WHITE && f.box.w > 40 && f.box.h > 24 && f.box.w * f.box.h < page.w * page.h * 0.97 && tables.none { it.box.touches(f.box) } &&
            page.glyphs.count { !it.blank && f.box.has(it.cx, it.cy) } > 12 && page.shapes.none { it.within(f.box) && it.w > 30 && it.h > 30 }
    }

    private fun decorate(page: PageContent, lines: List<Line>, tables: List<Grid>, figures: List<Box>) {
        for (f in page.fills) {
            val on = lines.filter { f.box.has(it.box.cx, it.box.cy) && it.x0 >= f.box.l - 1 && it.x1 <= f.box.r + 1 }
            if (f.color != WordReader.WHITE && on.size == 1 && f.box.h < on[0].size * 2.6 && f.box.w > 60) {
                on[0].shade = f.color
                backs[page] = backs[page].orEmpty() - f
            }
        }
        for (r in page.rules) {
            if (!r.flat || r.box.w < 40 || tables.any { r.box.within(it.box.grow(2.0)) } || figures.any { r.box.within(it.grow(2.0)) }) continue
            val line = lines.filter { r.box.cy - it.base in -0.5..it.size * 1.3 && it.x0 < r.box.r && it.x1 > r.box.l }.maxByOrNull { it.base } ?: continue
            if (r.box.w > (line.x1 - line.x0) * 1.15 || r.box.cy - line.base > line.size * 0.3) line.rule = r
        }
    }

    private fun underline(rules: List<Rule>, glyphs: List<Glyph>) {
        for (r in rules) if (r.flat) {
            val over = glyphs.filter { !it.blank && r.box.cy - it.base in -0.5..it.style.size * 0.28 && it.cx in r.box.l - 0.5..r.box.r + 0.5 }
            // Wider than the words above it: a line across the column, not an underline.
            if (over.isEmpty() || r.box.r - over.maxOf { it.x1 } > 12 || over.minOf { it.x0 } - r.box.l > 12) continue
            for (g in glyphs) if (r.box.cy - g.base in -0.5..g.style.size * 0.28 && g.cx in r.box.l - 0.5..r.box.r + 0.5) g.style = g.style.copy(underline = true)
        }
    }

    private fun grids(page: PageContent): List<Grid> {
        fun merged(list: List<Rule>, flat: Boolean): List<Rule> {
            fun pos(r: Rule) = if (flat) r.box.cy else r.box.cx
            fun a(r: Rule) = if (flat) r.box.l else r.box.t
            fun b(r: Rule) = if (flat) r.box.r else r.box.b
            val out = mutableListOf<Rule>()
            for (r in list.sortedWith(compareBy({ (pos(it) * 1.0).roundToInt() }, { a(it) }))) {
                val near = out.lastOrNull { abs(pos(it) - pos(r)) < 1.6 && a(r) <= b(it) + 2.5 && b(r) >= a(it) - 2.5 }
                if (near == null) out += r else out[out.lastIndexOf(near)] = Rule(near.box.union(r.box), near.color)
            }
            return out
        }
        val flat = merged(page.rules.filter { it.flat }, true).filter { it.box.w > 6 }
        val tall = merged(page.rules.filter { !it.flat }, false).filter { it.box.h > 4 }
        val all = flat + tall
        val group = IntArray(all.size) { it }
        fun root(i: Int): Int = if (group[i] == i) i else root(group[i]).also { group[i] = it }
        for (i in flat.indices) for (j in tall.indices) {
            if (flat[i].box.grow(2.5).touches(tall[j].box)) group[root(i)] = root(flat.size + j)
        }
        return all.indices.groupBy { root(it) }.values.mapNotNull { ids ->
            val rules = ids.map { all[it] }
            val ys = distinct(rules.filter { it.flat }.map { it.box.cy })
            val xs = distinct(rules.filter { !it.flat }.map { it.box.cx })
            if (ys.size < 2 || xs.size < 2) return@mapNotNull null
            val grid = Grid(xs, ys, rules)
            grid.takeIf { it.box.w > 24 && it.box.h > 10 && page.glyphs.any { g -> !g.blank && it.box.has(g.cx, g.cy) } && !(it.box.w > page.w * 0.9 && xs.size == 2) }
        }.let { found -> found.filter { g -> found.none { it !== g && g.box.within(it.box.grow(1.0)) } } }
    }

    private fun distinct(values: List<Double>): List<Double> {
        val out = mutableListOf<MutableList<Double>>()
        for (v in values.sorted()) if (out.isEmpty() || v - out.last().last() > 3) out += mutableListOf(v) else out.last() += v
        return out.map { it.average() }
    }

    private fun figures(page: PageContent, tables: List<Grid>, panels: List<Fill>): List<Box> {
        val letters = page.glyphs.sumOf { if (it.blank) 0 else it.text.length }
        val sheet = page.w * page.h
        val parts = (page.images + page.shapes + page.fills.filter { it.color != WordReader.WHITE && it !in panels && it.box.w > 3 && it.box.h > 3 && !behindText(it, page) }.map { it.box })
            // Something behind the whole page is paper, a watermark or a scan that already has its text.
            .filter { it.w > 1 && it.h > 1 && (it.w * it.h < sheet * 0.8 || letters < 40) }
            .filter { b -> tables.none { b.within(it.box.grow(2.0)) && (b.w > it.box.w * 0.9 || b.w < 8 || b.h < 8 || page.fills.any { f -> f.box == b }) } }
        val groups = mutableListOf<Box>()
        for (p in parts) {
            var box = p
            while (true) {
                val hit = groups.filter { it.grow(5.0).touches(box) }
                if (hit.isEmpty()) break
                groups.removeAll(hit)
                box = hit.fold(box, Box::union)
            }
            groups += box
        }
        // Straight lines that belong to a drawing, such as its axes and arrows.
        val extra = page.rules.filter { r -> tables.none { r.box.within(it.box.grow(2.0)) } }
        return groups.filter { it.w > 7 && it.h > 7 }.map { g ->
            if (page.images.any { g.within(it.grow(0.5)) }) g else extra.filter { it.box.touches(g.grow(3.0)) && it.box.w < page.w * 0.6 }.fold(g) { a, r -> a.union(r.box) }
        }.map { it.clip(Box(0.0, 0.0, page.w, page.h)) }
    }

    private fun behindText(f: Fill, page: PageContent) = f.box.h < 60 && page.glyphs.any { !it.blank && f.box.has(it.cx, it.cy) } &&
        page.shapes.none { it.touches(f.box) && it.w > 8 }

    // Columns

    /** A stretch of page and its columns, before the lines in them are read. */
    private class Draft(val columns: MutableList<Pair<List<Item>, Box>>)

    /** A page whose column holds only short lines still has the same columns as its neighbours. */
    private fun align(drafts: List<Draft>) {
        val groups = mutableListOf<MutableList<Draft>>()
        for (d in drafts.filter { it.columns.size > 1 }) {
            val g = groups.firstOrNull { g -> g[0].columns.size == d.columns.size && g[0].columns.zip(d.columns).all { (a, b) -> abs(a.second.l - b.second.l) < 14 } }
            if (g != null) g += d else groups += mutableListOf(d)
        }
        for (g in groups) for (k in g[0].columns.indices) {
            val l = g.map { it.columns[k].second.l }.sorted()[g.size / 4]
            val limit = if (k + 1 < g[0].columns.size) g.minOf { it.columns[k + 1].second.l } - 4 else 1e9
            val r = g.map { it.columns[k].second.r }.filter { it < limit }.maxOrNull() ?: continue
            for (d in g) d.columns[k] = d.columns[k].first to d.columns[k].second.copy(l = l, r = r)
        }
    }

    private fun split(page: Int, items: List<Item>, area: Box, out: MutableList<Draft>) {
        if (items.isEmpty()) return
        val band = side(page, items) ?: band(items)
        if (band == null) {
            out += Draft(mutableListOf(items to Box(area.l, items.minOf { it.box.t }, area.r, items.maxOf { it.box.b })))
            return
        }
        val (x, t, b) = band
        val (above, rest) = items.partition { it.box.cy < t }
        val (below, inside) = rest.partition { it.box.cy > b }
        split(page, above, area, out)
        val left = inside.filter { it.box.cx < x }
        val right = inside.filter { it.box.cx >= x }
        val halves = mutableListOf(left, right)
        // Newspapers and leaflets: the halves may hold columns of their own.
        while (halves.size < 6) {
            val i = halves.indices.firstOrNull { k -> band(halves[k])?.let { (_, ht, hb) -> hb - ht > (b - t) * 0.8 } == true } ?: break
            val cut = band(halves[i])!!.first
            val whole = halves.removeAt(i)
            halves.addAll(i, listOf(whole.filter { it.box.cx < cut }, whole.filter { it.box.cx >= cut }))
        }
        val columns = halves.mapIndexed { i, half ->
            fun lines(h: List<Item>) = h.filter { it.figure == null }.ifEmpty { h }
            val l = if (i == 0) min(area.l, half.minOf { it.box.l }) else lines(half).minOf { it.box.l }
            // On a coloured strip the text keeps the same distance from both sides.
            val strip = backs[pages[page]].orEmpty().firstOrNull { f -> i == 0 && abs(f.box.r - x) < 1 }
            val r = if (i == halves.size - 1) max(area.r, lines(half).maxOf { it.box.r }) else max(lines(half).maxOf { it.box.r }, if (strip != null) strip.box.r - (l - strip.box.l) else 0.0)
            half to Box(l, half.minOf { it.box.t }, r, half.maxOf { it.box.b })
        }
        out += Draft(columns.toMutableList())
        split(page, below, area, out)
    }

    /** A coloured strip down one side is a column, however short the lines on it are. */
    private fun side(page: Int, items: List<Item>): Triple<Double, Double, Double>? {
        val p = pages[page]
        val strip = backs[p].orEmpty().firstOrNull { it.box.h > p.h * 0.45 && it.box.w < p.w * 0.6 && (it.box.l < p.w * 0.1 || it.box.r > p.w * 0.9) } ?: return null
        val x = if (strip.box.l < p.w * 0.1) strip.box.r else strip.box.l
        val (cross, free) = items.partition { it.box.l < x - 2 && it.box.r > x + 2 }
        val top = cross.filter { c -> free.none { it.box.b < c.box.t } }.maxOfOrNull { it.box.b } ?: -1.0
        if (cross.any { it.box.t > top } || free.none { it.box.cx < x } || free.none { it.box.cx > x }) return null
        return Triple(x, top, 1e9)
    }

    /** The tallest stretch of the page with an empty lane down the middle and real text on both sides. */
    private fun band(items: List<Item>): Triple<Double, Double, Double>? {
        val lines = items.mapNotNull { it.line }
        if (lines.size < 8) return null
        val size = lines.map { it.size }.sorted()[lines.size / 2]
        val l = items.minOf { it.box.l }
        val w = items.maxOf { it.box.r } - l
        if (w < size * 20) return null
        val sorted = items.sortedBy { it.box.t }
        var best: Triple<Double, Double, Double>? = null
        var score = 0.0
        for (x in sorted.map { it.box.r + 1.5 }.filter { it - l in w * 0.15..w * 0.85 }.map { (it * 2).roundToInt() / 2.0 }.toSet()) {
            val run = mutableListOf<Item>()
            fun close() {
                if (run.isEmpty()) return
                val left = run.filter { it.box.r <= x }
                val right = run.filter { it.box.l >= x }
                if (left.isNotEmpty() && right.isNotEmpty()) {
                    val gap = right.minOf { it.box.l } - left.maxOf { it.box.r }
                    val height = min(filled(left, size), filled(right, size))
                    if (gap > size * 0.7 && height >= 5 && columnLike(left) && columnLike(right) && height + gap / 1000 > score) {
                        score = height + gap / 1000
                        best = Triple(right.minOf { it.box.l } - gap / 2, run.minOf { it.box.t } - 0.1, run.maxOf { it.box.b } + 0.1)
                    }
                }
                run.clear()
            }
            for (item in sorted) if (item.box.l < x && item.box.r > x) close() else run += item
            close()
        }
        return best
    }

    private fun filled(items: List<Item>, size: Double) = items.sumOf { if (it.line != null) 1.0 else it.box.h / (size * 1.2) }

    /** Text wraps at the edge of a column; labels and form fields stop wherever they like. */
    private fun columnLike(items: List<Item>): Boolean {
        val lines = items.mapNotNull { it.line }
        if (lines.size < 4) return items.size > lines.size
        val l = items.minOf { it.box.l }
        val w = items.maxOf { it.box.r } - l
        return lines.count { it.x1 - l > w * 0.72 } >= lines.size * 0.45
    }

    // Lines to paragraphs

    private fun column(page: Int, items: List<Item>, box: Box): Column {
        val lines = items.mapNotNull { it.line }
        val others = items.filter { it.line == null }.toMutableList()
        val floating = others.filter { o -> o.figure != null && lines.any { l -> l.base > o.box.t + 2 && l.base < o.box.b - 2 && (l.x0 > o.box.r - 4 || l.x1 < o.box.l + 4) } }
        others.removeAll(floating)
        val blocks = mutableListOf<Block>()
        var bottom = box.t
        val pending = mutableListOf<Line>()
        fun flush() {
            if (pending.isEmpty()) return
            blocks += paragraphs(pending, box, bottom)
            bottom = max(bottom, pending.maxOf { it.base } + pending.last().size * 0.25)
            pending.clear()
        }
        for (item in (lines.map { Item(it.box, line = it) } + others).sortedBy { if (it.line != null) it.line.base - it.line.size * 0.4 else it.box.t }) {
            if (item.line != null) {
                pending += item.line
                continue
            }
            flush()
            val block = if (item.table != null) table(item.table, box) else Figure(page, item.box).also { f ->
                f.align = if (abs(f.box.cx - box.cx) < box.w * 0.06) Align.CENTER else if (abs(f.box.r - box.r) < 3 && f.box.l > box.cx) Align.RIGHT else Align.LEFT
                f.left = max(0.0, f.box.l - box.l)
            }
            block.before = max(0.0, item.box.t - bottom)
            if (blocks.isEmpty()) block.before = 0.0
            blocks += block
            bottom = item.box.b
        }
        flush()
        for (f in floating) {
            val figure = Figure(page, f.box)
            val host = blocks.filterIsInstance<Para>().firstOrNull() ?: Para(mutableListOf()).also { blocks.add(0, it) }
            host.floats += figure
        }
        return Column(box, blocks)
    }

    private val marker = Regex("^(\\(?\\d{1,3}[.)]|\\[\\d{1,3}]|\\(?[a-zA-Z][.)]|\\(?[ivxIVX]{1,5}[.)]|\\d{1,2}(\\.\\d{1,2}){1,4}\\.?|[\\u2022\\u25CF\\u25CB\\u25AA\\u25A0\\u25A1\\u27A2\\u2713\\u2013\\u2014*-])(?=\\s|$)")

    private fun paragraphs(all: List<Line>, box: Box, from: Double): List<Para> {
        val rows = rows(all)
        val edge = box.r
        val full = rows.count { it.last().x1 > edge - 1.8 }
        val justified = full >= 2 && full >= rows.size * 0.4
        val out = mutableListOf<Para>()
        var group = mutableListOf(rows.first())
        var previous: List<Line>? = null
        val gaps = rows.zipWithNext { a, b -> b.first().base - a.first().base }

        fun leading(size: Double): Double {
            val near = rows.zipWithNext().zip(gaps).filter { (p, g) -> abs(p.first.first().size - size) < 0.6 && abs(p.second.first().size - size) < 0.6 && g < size * 2.6 }.map { it.second }.sorted()
            val tight = near.firstOrNull()?.let { low -> near.filter { it < low * 1.08 } }.orEmpty()
            // Two lone lines may have an empty one between them, so the rest of the document has a say.
            return if (tight.size >= 3 || tight.isNotEmpty() && tight[0] < size * 1.3) tight.average() else leadings[(size * 2).roundToInt()] ?: (size * 1.15)
        }

        fun close() {
            val p = if (group.size == 1) row(group.single(), box) else wrapped(group, box, justified)
            dress(p, group)
            p.leading = if (group.size > 1) (group.last().first().base - group.first().first().base) / (group.size - 1) else {
                val size = group.single().first().size
                val near = out.lastOrNull()?.takeIf { previous != null && abs(previous!!.first().size - size) < 0.6 }?.leading
                if (near != null && group.first().first().base - previous!!.first().base >= near * 0.98) near else leading(size)
            }
            val top = group.first().first().base - p.leading
            val prior = previous
            p.before = if (prior != null) max(0.0, top - prior.first().base) else if (out.isEmpty() && from <= box.t) 0.0 else max(0.0, group.first().minOf { it.box.t } - from - p.leading * 0.15)
            if (p.before < p.leading * 0.08) p.before = 0.0
            p.lastFull = group.last().last().x1 > edge - group.last().last().size * 1.5
            out += p
            previous = group.last()
        }

        for ((i, next) in rows.withIndex().drop(1)) {
            val prev = rows[i - 1]
            val gap = gaps[i - 1]
            val size = next.first().size
            val ahead = gaps.getOrNull(i)?.takeIf { abs(rows[i + 1].first().size - size) < 0.7 }
            // The paragraph's own spacing counts most; documents mix single and one-and-a-half.
            val usual = when {
                group.size > 1 -> (group.last().first().base - group.first().first().base) / (group.size - 1)
                ahead != null && gap < size * 2.3 && ahead > gap * 0.93 && prev.last().x1 > edge - size * 4 -> gap
                else -> leading(size)
            }
            if (starts(group, prev, next, gap, usual, box, justified)) {
                close()
                group = mutableListOf(next)
            } else group += next
        }
        close()
        out.firstOrNull()?.opens = marker.containsMatchIn(out.first().text) || out.first().first > 4 || out.first().align == Align.CENTER
        return out
    }

    /** Whether [next] begins a new paragraph after [prev]. */
    private fun starts(group: List<List<Line>>, prev: List<Line>, next: List<Line>, gap: Double, leading: Double, box: Box, justified: Boolean): Boolean {
        val a = prev.last()
        val b = next.first()
        val em = b.size
        if (abs(a.size - b.size) > 0.7 || a.rule != null || a.shade != b.shade) return true
        if (gap > leading * 1.22 || gap < em * 0.7) return true
        if (marker.containsMatchIn(next.joinToString(" ") { it.text })) {
            // "-" or "1." can also just happen to start a line in the middle of a sentence.
            val lead = group.first().first().x0
            if (!justified || a.x1 < box.r - em * 1.2 || b.x0 < lead + 1 && marker.containsMatchIn(group.first().joinToString(" ") { it.text }) || b.x0 > group.last().first().x0 + 1) return true
        }
        val hanging = group.first().size > 1 && group.size == 1 && abs(group.first().last().x0 - b.x0) < 2.5
        if (group.first().size > 1 && group.size == 1 && !hanging) return true
        if (next.size > 1) return true
        if (a.bold != b.bold && (group.all { r -> r.all { it.bold } } || b.bold && a.x1 < box.r - em * 2)) return true
        // Trailing spaces are centred along with the words, which nudges them off the middle.
        val off = em * 0.45
        val center = abs((a.x0 + a.x1) / 2 - box.cx) < off && abs((b.x0 + b.x1) / 2 - box.cx) < off && (abs(a.x0 - b.x0) > 1 || a.x0 > box.l + em)
        // Would the first word of the next line have fitted on this one? Then the break was on purpose.
        val word = b.glyphs.dropWhile { it.blank }.takeWhile { !it.blank }
        val need = word.last().x1 - word.first().x0 + em * 0.25
        if (center) return a.x1 - a.x0 + need < box.w - em
        if (a.x1 + need < box.r - em * (if (justified) 0.2 else 0.5)) return true
        // A first line set in from the body above it.
        val body = if (group.size > 1) group.drop(1).minOf { it.first().x0 } else null
        if (body != null && b.x0 > body + em * 0.7) return true
        if (body != null && b.x0 < body - em * 0.7) return true
        if (body == null && b.x0 > group.first().first().x0 + em * 0.7 && !hanging && !marker.containsMatchIn(group.first().joinToString(" ") { it.text })) {
            return !(a.x1 > box.r - em * 2 && group.first().first().x0 < box.l + 2)
        }
        return false
    }

    private fun wrapped(rows: List<List<Line>>, box: Box, justified: Boolean): Para {
        val first = rows.first()
        val rest = rows.drop(1).map { it.first() }
        val lines = rows.flatten()
        val p = Para(mutableListOf())
        val body = rest.minOf { it.x0 }
        val centered = lines.all { abs((it.x0 + it.x1) / 2 - box.cx) < it.size * 0.45 } && abs(lines.map { (it.x0 + it.x1) / 2 }.average() - box.cx) < 3 &&
            lines.maxOf { it.x0 } - lines.minOf { it.x0 } > 1.5
        val right = lines.all { abs(it.x1 - box.r) < 2 } && lines.maxOf { it.x0 } - body > 12 && rest.map { it.x0 }.let { it.max() - it.min() } > 6
        when {
            centered -> p.align = Align.CENTER
            right && !justified -> p.align = Align.RIGHT
            else -> {
                val reach = rows.dropLast(1).map { it.last().x1 }
                val far = reach.max()
                p.align = if (reach.count { it > far - 1.8 } >= reach.size * 0.85 && (reach.size > 1 || justified && far > box.r - 2)) Align.BOTH else Align.LEFT
                p.left = max(0.0, body - box.l)
                p.first = first.first().x0 - body
                if (abs(p.first) < 1.5) p.first = 0.0
                if (p.align == Align.BOTH && rows.size > 2 && box.r - far > 6) p.right = box.r - far
            }
        }
        val hang = p.first < 0 && p.align != Align.CENTER
        write(p, first, box, hangAt = if (hang) body else null)
        for (row in rows.drop(1)) {
            glue(p)
            write(p, row, box, null)
        }
        tidy(p)
        return p
    }

    /** One line on its own, which may be a heading, a title, or pieces set apart with tabs. */
    private fun row(row: List<Line>, box: Box): Para {
        val p = Para(mutableListOf())
        val l = row.first().x0
        val r = row.last().x1
        val center = abs((l + r) / 2 - box.cx) < row.first().size * 0.35 && l > box.l + min(8.0, box.w * 0.08)
        when {
            row.size == 1 && center -> p.align = Align.CENTER
            row.size == 1 && abs(r - box.r) < 2.5 && l > box.cx -> p.align = Align.RIGHT
            else -> p.left = max(0.0, l - box.l)
        }
        val label = marker.find(row.joinToString(" ") { it.text })
        if (label != null && p.align == Align.LEFT) {
            val text = row.flatMap { it.glyphs }.dropWhile { it.blank }
            var seen = 0
            val start = text.dropWhile { g -> seen += if (g.blank) 0 else g.text.length; seen <= label.value.length || g.blank }.firstOrNull()
            if (start != null && start.x0 - l > row.first().size * 0.9) {
                p.left = start.x0 - box.l
                p.first = l - start.x0
                write(p, row, box, hangAt = start.x0)
                tidy(p)
                return p
            }
        }
        write(p, row, box, null)
        tidy(p)
        return p
    }

    private fun dress(p: Para, rows: List<List<Line>>) {
        rows.last().firstNotNullOfOrNull { it.rule }?.let {
            p.border = true
            p.borderColor = it.color
        }
        if (rows.all { r -> r.all { it.shade >= 0 } }) p.shade = rows[0][0].shade
    }

    private fun glue(p: Para) {
        val last = p.runs.lastOrNull() ?: return
        if (last.text.endsWith(" ") || last.text.endsWith("-") && last.text.dropLast(1).lastOrNull()?.isLetter() == true || last.text.endsWith("/")) return
        last.text += " "
    }

    private fun put(p: Para, text: String, style: TextStyle) {
        val s = style.copy(size = (style.size * 2).roundToInt() / 2.0)
        val last = p.runs.lastOrNull()
        when {
            last != null && last.style == s -> last.text += text
            // A space has no looks of its own; keeping it with its neighbour keeps the runs few.
            last != null && text.isBlank() && text != "\t" && !last.style.underline -> last.text += text
            else -> p.runs += Run(text, s)
        }
    }

    private fun write(p: Para, row: List<Line>, box: Box, hangAt: Double?) {
        val tabs = p.tabs.toMutableList()
        var hang = hangAt
        for ((i, line) in row.withIndex()) {
            if (i > 0) {
                val style = line.glyphs.first { !it.blank }.style.copy(underline = false, shift = 0)
                if (hang != null && abs(line.x0 - hang) < 2.5) {
                    put(p, "\t", style)
                    hang = null
                } else {
                    val toRight = i == row.size - 1 && box.r - line.x1 < 3 && line.x0 > box.cx
                    tabs += if (toRight) Tab(box.r - box.l, right = true) else Tab(line.x0 - box.l)
                    put(p, "\t", style)
                }
            }
            val glyphs = line.glyphs.dropWhile { it.blank }.dropLastWhile { it.blank }
            var k = 0
            while (k < glyphs.size) {
                val g = glyphs[k]
                if (g.blank || k > 0 && g.x0 - glyphs[k - 1].x1 > g.style.size * 0.16) {
                    val from = if (k > 0) glyphs[k - 1].x1 else g.x0
                    var blanks = 0
                    while (glyphs[k].blank) {
                        k++
                        blanks++
                    }
                    val to = glyphs[k]
                    val width = to.x0 - from
                    val size = to.style.size
                    when {
                        hang != null && abs(to.x0 - hang) < 2.5 && width > size * 0.3 -> {
                            put(p, "\t", glyphs[max(0, k - 1)].style.copy(underline = false, shift = 0))
                            hang = null
                        }
                        (blanks > 2 || blanks == 0) && width > size * 1.4 -> {
                            tabs += Tab(to.x0 - box.l)
                            put(p, "\t", to.style.copy(underline = false, shift = 0))
                        }
                        blanks == 0 && glyphs[k - 1].text == ":" && width > size * 0.45 -> {
                            tabs += Tab(to.x0 - box.l)
                            put(p, "\t", to.style.copy(underline = false, shift = 0))
                        }
                        else -> put(p, " ".repeat(max(1, blanks)), glyphs[max(0, k - 1)].style)
                    }
                    put(p, to.text, to.style)
                } else put(p, g.text, g.style)
                k++
            }
        }
        p.tabs = tabs.distinctBy { (it.at / 2).roundToInt() to it.right }
    }

    private val dotted = Regex("[ .\\u2026_]*(\\.[ ]?|\\u2026){5,}[ .]*\\t?[ .]*")

    private fun tidy(p: Para) {
        // Tables of contents: the dots become a real leader, so the numbers stay in line when edited.
        val text = p.text
        val dots = dotted.find(text)
        if (dots != null && p.runs.size <= 6 && text.substring(dots.range.last + 1).trim().length in 1..8 && text.substring(dots.range.last + 1).trim().all { it.isLetterOrDigit() }) {
            val end = text.substring(dots.range.last + 1).trim()
            val style = p.runs.last { it.text.isNotBlank() }.style
            var left = dots.range.first
            val kept = mutableListOf<Run>()
            for (r in p.runs) {
                if (left <= 0) break
                kept += Run(r.text.take(left), r.style)
                left -= r.text.length
            }
            p.runs.clear()
            p.runs += kept
            p.runs += Run("\t$end", style)
            p.tabs = p.tabs.filter { !it.right && it.at < 60 } + Tab(-1.0, right = true, dots = true)
            if (p.align != Align.LEFT) p.align = Align.LEFT
        }
        p.runs.removeAll { it.text.isEmpty() }
    }

    // Tables

    private fun table(g: Grid, box: Box): Table {
        val page = owner[g]!!
        val cols = g.xs.size - 1
        val rows = g.ys.size - 1
        val flat = g.rules.filter { it.flat }
        val tall = g.rules.filter { !it.flat }
        fun right(c: Int, r: Int) = tall.any { abs(it.box.cx - g.xs[c + 1]) < 3.2 && it.box.t < (g.ys[r] + g.ys[r + 1]) / 2 && it.box.b > (g.ys[r] + g.ys[r + 1]) / 2 }
        fun under(c: Int, r: Int) = flat.any { abs(it.box.cy - g.ys[r + 1]) < 3.2 && it.box.l < (g.xs[c] + g.xs[c + 1]) / 2 && it.box.r > (g.xs[c] + g.xs[c + 1]) / 2 }
        // Looked up once here, not once for every cell.
        val inside = page.glyphs.filter { g.box.grow(1.0).has(it.cx, it.cy) }
        val pad = inside.filter { !it.blank && g.box.has(it.cx, it.cy) }.minOfOrNull { t ->
            min(g.xs.filter { it <= t.cx }.maxOrNull()?.let { t.x0 - it } ?: PAD, g.xs.filter { it >= t.cx }.minOrNull()?.let { it - t.x1 } ?: PAD)
        }?.let { (it - 0.3).coerceIn(0.0, PAD) } ?: PAD
        val used = Array(rows) { BooleanArray(cols) }
        val cells = mutableListOf<Cell>()
        for (r in 0 until rows) for (c in 0 until cols) {
            if (used[r][c]) continue
            var cw = 1
            while (c + cw < cols && !used[r][c + cw] && !right(c + cw - 1, r)) cw++
            var ch = 1
            while (r + ch < rows && (c until c + cw).all { !under(it, r + ch - 1) && !used[r + ch][it] } && (c until c + cw - 1).none { right(it, r + ch) }) ch++
            for (y in r until r + ch) for (x in c until c + cw) used[y][x] = true
            val cell = Cell(c, r, cw, ch, Box(g.xs[c], g.ys[r], g.xs[c + cw], g.ys[r + ch]))
            cell.edges[0] = if (c == 0) tall.any { abs(it.box.cx - g.xs[0]) < 3.2 && it.box.touches(cell.box) } else right(c - 1, r)
            cell.edges[1] = if (r == 0) flat.any { abs(it.box.cy - g.ys[0]) < 3.2 && it.box.l < cell.box.cx && it.box.r > cell.box.cx } else under(c, r - 1)
            cell.edges[2] = right(c + cw - 1, r)
            cell.edges[3] = under(c, r + ch - 1)
            fillCell(cell, page, inside, pad)
            cells += cell
        }
        return Table(g.xs.zipWithNext { a, b -> b - a }, g.ys.zipWithNext { a, b -> b - a }, cells).also {
            it.left = g.xs.first() - box.l
            it.pad = pad
        }
    }

    private fun fillCell(cell: Cell, page: PageContent, glyphs: List<Glyph>, pad: Double) {
        val lines = lines(glyphs.filter { cell.box.has(it.cx, it.cy) })
        page.fills.lastOrNull { it.color != WordReader.WHITE && it.box.clip(cell.box).let { c -> c.w > cell.box.w * 0.8 && c.h > cell.box.h * 0.8 } }?.let { cell.fill = it.color }
        val pictures = page.images.filter { it.within(cell.box.grow(2.0)) && it.w > 8 && it.h > 8 }
        val inner = Box(cell.box.l + pad, cell.box.t, cell.box.r - pad, cell.box.b)
        val blocks = mutableListOf<Block>()
        val number = pages.indexOf(page)
        for (f in pictures) blocks += Figure(number, f).also { it.align = if (abs(f.cx - inner.cx) < 4) Align.CENTER else Align.LEFT }
        if (lines.isNotEmpty()) {
            val text = paragraphs(lines, inner, cell.box.t)
            text.first().before = 0.0
            blocks += text
            val above = lines.minOf { it.box.t } - cell.box.t
            val below = cell.box.b - lines.maxOf { it.box.b }
            cell.middle = above > 0.8 && abs(above - below) < lines.first().size * (if (above > lines.first().size * 0.5) 0.7 else 0.35)
        }
        cell.blocks = blocks
    }

    // Across pages

    private fun joinPages(sections: MutableList<Section>, area: Box) {
        var last: Column? = null
        var lastBottom = area.b
        val kept = mutableListOf<Section>()
        for (s in sections) {
            for ((i, c) in s.columns.withIndex()) {
                val before = last
                if (before != null && (i > 0 || s.newPage)) {
                    val a = before.blocks.lastOrNull()
                    val b = c.blocks.firstOrNull()
                    if (a is Para && b is Para && a.lastFull && !b.opens && a.align != Align.CENTER && a.outline < 0 && same(a, b)) {
                        glue(a)
                        a.runs += b.runs
                        a.floats += b.floats
                        a.lastFull = b.lastFull
                        c.blocks.removeAt(0)
                        c.joined = true
                    } else if (a is Table && b is Table && a.widths.size == b.widths.size && a.widths.zip(b.widths).all { (x, y) -> abs(x - y) < 4 }) {
                        append(a, b)
                        c.blocks.removeAt(0)
                        c.joined = true
                    } else {
                        c.forced = lastBottom - before.box.b > 1.4 * ((a as? Para)?.leading ?: 12.0)
                    }
                }
                if (c.blocks.isNotEmpty() || c.joined) last = if (c.blocks.isEmpty()) before else c
                lastBottom = if (s.columns.size > 1) s.columns.maxOf { it.box.b }.let { b -> if (sections.any { it.page == s.page && it !== s && it.columns[0].box.t > b - 1 }) b else area.b } else area.b
            }
        }
        for (s in sections) {
            val p = kept.lastOrNull()
            if (p != null && p.columns.size == s.columns.size && p.columns.zip(s.columns).all { (a, b) -> abs(a.box.l - b.box.l) < 12 && abs(a.box.r - b.box.r) < 14 }) {
                // The same shape carries on, so it is one section that simply flows on.
                p.more += s
            } else kept += s
        }
        sections.clear()
        sections += kept
    }

    private fun same(a: Para, b: Para): Boolean {
        val x = a.runs.lastOrNull { it.text.isNotBlank() }?.style ?: return false
        val y = b.runs.firstOrNull { it.text.isNotBlank() }?.style ?: return false
        return x.family == y.family && abs(x.size - y.size) < 0.6
    }

    private fun append(a: Table, b: Table) {
        fun text(t: Table) = t.cells.filter { it.row == 0 }.joinToString("|") { c -> c.blocks.filterIsInstance<Para>().joinToString(" ") { it.text.trim() } }
        val repeat = text(a) == text(b) && text(a).length > 3
        val skip = if (repeat) 1 else 0
        if (repeat) a.header = 1
        val offset = a.heights.size - skip
        a.cells = a.cells + b.cells.filter { it.row >= skip }.map { c ->
            Cell(c.col, c.row + offset, c.cols, c.rows, c.box).also { n ->
                n.blocks = c.blocks
                n.fill = c.fill
                n.middle = c.middle
                c.edges.copyInto(n.edges)
            }
        }
        a.heights = a.heights + b.heights.drop(skip)
    }

    /** Headings show up in Word's navigation pane. Judged by looks: short, bold, and numbered or large. */
    private fun outline(sections: List<Section>) {
        val paras = sections.flatMap { s -> (listOf(s) + s.more).flatMap { it.columns } }.flatMap { it.blocks }.filterIsInstance<Para>()
        val body = paras.flatMap { p -> p.runs.map { it.style.size to it.text.length } }.groupBy({ it.first }, { it.second }).maxByOrNull { it.value.sum() }?.key ?: 11.0
        for (p in paras) {
            val text = p.text.trim()
            val words = p.runs.filter { it.text.isNotBlank() }
            if (text.length !in 3..140 || text.last() in ".,;:" || words.isEmpty() || !words.all { it.style.bold }) continue
            val number = Regex("^(\\d{1,2}(?:\\.\\d{1,2})*)\\.?\\s").find(text)
            p.outline = when {
                number != null -> min(number.groupValues[1].count { it == '.' }, 5)
                Regex("^(BAB|CHAPTER)\\s+[IVX\\d]+").containsMatchIn(text) || words.maxOf { it.style.size } > body * 1.25 -> 0
                text.length < 60 && text.any { it.isLetter() } && text == text.uppercase() -> 0
                else -> -1
            }
        }
    }

    companion object {
        /** Stands for the page number in headers and footers. */
        const val PAGE = "\u0001"

        /** Word's own space between a table border and its text. */
        const val PAD = 5.4
    }
}
