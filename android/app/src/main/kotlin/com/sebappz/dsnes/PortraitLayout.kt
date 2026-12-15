package com.sebappz.dsnes

/**
 * Where things go on a phone held upright, in pixels from the top of a
 * [w] x [h] window: the picture's area, the panel's and the on-screen pad's.
 *
 * Defaults: the picture starts below the camera cutout ([cutoutTop]); with
 * the game's panel it sits at the top, the panel under it and the pad at the
 * bottom; without one it is centered in the room above the pad. The pad
 * keeps a margin of 7% of the height under it.
 *
 * Settings → Controls → Adjust position can move the picture ([gameTop],
 * a fraction of the height) and the pad ([padTop], same), each kept on
 * screen; a negative value keeps the default. The pad may cover the picture
 * (it is drawn over it). The panel then gets the room under the picture, up
 * to the pad if the pad is below it.
 */
data class PortraitLayout(
    /** The picture is centered in [gameTop, gameBottom). */
    val gameTop: Int,
    val gameBottom: Int,
    /** The panel's area (empty when there is no panel). */
    val panelTop: Int,
    val panelBottom: Int,
    /** The pad's area (empty when it is hidden). */
    val padTop: Int,
    val padBottom: Int,
) {
    companion object {
        /** The pad's height: what TouchControls needs for its 5.6 units. */
        fun padHeight(w: Int, h: Int, cutoutTop: Int) = minOf((h - cutoutTop) / 2, w * 3 / 5)

        fun of(
            w: Int,
            h: Int,
            cutoutTop: Int,
            padShown: Boolean,
            panel: Boolean,
            gameTop: Float = -1f,
            padTop: Float = -1f,
        ): PortraitLayout {
            val room = h - cutoutTop
            val ch = if (padShown) padHeight(w, h, cutoutTop) else 0
            val pt = when {
                !padShown -> h
                padTop >= 0f -> (padTop * h).toInt().coerceIn(0, h - ch)
                else -> h - h * 7 / 100 - ch
            }
            val pb = if (padShown) pt + ch else h
            if (gameTop >= 0f) {
                val gh = minOf(w * 3 / 4, room)
                val gt = (gameTop * h).toInt().coerceIn(cutoutTop, maxOf(cutoutTop, h - gh))
                val gb = gt + gh
                val panelBottom = if (pt > gb) pt else h
                return if (panel) PortraitLayout(gt, gb, gb, panelBottom, pt, pb)
                else PortraitLayout(gt, gb, gb, gb, pt, pb)
            }
            if (!panel) return PortraitLayout(cutoutTop, pt, pt, pt, pt, pb)
            val gh = minOf(w * 3 / 4, room / 2)
            return PortraitLayout(cutoutTop, cutoutTop + gh, cutoutTop + gh, pt, pt, pb)
        }
    }
}
