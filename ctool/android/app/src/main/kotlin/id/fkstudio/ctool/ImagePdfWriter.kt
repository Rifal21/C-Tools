package id.fkstudio.ctool

import java.io.Closeable
import java.io.OutputStream
import java.util.Locale

/**
 * Writes a PDF made of one JPEG per page, straight to the stream. Only the current page is in
 * memory, so fifty 12 MP photos need no more RAM than one.
 */
class ImagePdfWriter(private val out: OutputStream) : Closeable {
    private var position = 0L
    private val offsets = ArrayList<Long>()
    private var pages = 0

    init {
        raw("%PDF-1.4\n%âãÏÓ\n".toByteArray(Charsets.ISO_8859_1))
        // Objects 1 (catalog) and 2 (page tree) are written last, once the page count is known.
        offsets.add(0)
        offsets.add(0)
    }

    /** All measures in points, origin at the bottom left. */
    fun addPage(
        jpeg: ByteArray, pixelWidth: Int, pixelHeight: Int,
        pageWidth: Double, pageHeight: Double,
        x: Double = 0.0, y: Double = 0.0, width: Double = pageWidth, height: Double = pageHeight,
    ) {
        val page = 3 + pages * 3
        val content = "q ${n(width)} 0 0 ${n(height)} ${n(x)} ${n(y)} cm /I Do Q\n"
        obj(
            "<</Type/Page/Parent 2 0 R/MediaBox[0 0 ${n(pageWidth)} ${n(pageHeight)}]" +
                "/Resources<</XObject<</I ${page + 2} 0 R>>>>/Contents ${page + 1} 0 R>>",
        )
        obj("<</Length ${content.length}>>\nstream\n${content}endstream")
        begin()
        text(
            "<</Type/XObject/Subtype/Image/Width $pixelWidth/Height $pixelHeight/BitsPerComponent 8" +
                "/ColorSpace/DeviceRGB/Filter/DCTDecode/Length ${jpeg.size}>>\nstream\n",
        )
        raw(jpeg)
        text("\nendstream\nendobj\n")
        pages++
    }

    override fun close() {
        offsets[0] = position
        text("1 0 obj\n<</Type/Catalog/Pages 2 0 R>>\nendobj\n")
        offsets[1] = position
        text("2 0 obj\n<</Type/Pages/Count $pages/Kids[")
        for (i in 0 until pages) text("${3 + i * 3} 0 R ")
        text("]>>\nendobj\n")
        val xref = position
        text("xref\n0 ${offsets.size + 1}\n0000000000 65535 f \n")
        for (o in offsets) text(String.format(Locale.US, "%010d 00000 n \n", o))
        text("trailer\n<</Size ${offsets.size + 1}/Root 1 0 R>>\nstartxref\n$xref\n%%EOF\n")
        out.close()
    }

    private fun begin() {
        offsets.add(position)
        text("${offsets.size} 0 obj\n")
    }

    private fun obj(body: String) {
        begin()
        text("$body\nendobj\n")
    }

    private fun text(s: String) = raw(s.toByteArray(Charsets.US_ASCII))

    private fun raw(b: ByteArray) {
        out.write(b)
        position += b.size
    }

    private fun n(v: Double) = String.format(Locale.US, "%.3f", v)
}
