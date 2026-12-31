pragma Singleton
import Quickshell

Singleton {
    id: root

    function mostReadable(bg, candidates) {
        const bgc = Qt.color(bg);
        const lum = c => {
            const lin = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
            return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
        };
        const bgL = lum(bgc);
        let best = candidates && candidates.length > 0 ? Qt.color(candidates[0]) : Qt.color("#FFFFFF");
        let bestRatio = -1;
        for (let i = 0; i < (candidates ? candidates.length : 0); i++) {
            const c = Qt.color(candidates[i]);
            const l = lum(c);
            const ratio = (Math.max(bgL, l) + 0.05) / (Math.min(bgL, l) + 0.05);
            if (ratio > bestRatio) {
                bestRatio = ratio;
                best = c;
            }
        }
        return best;
    }

    /**
     * Returns a color with the hue of color2 and the saturation, value, and alpha of color1.
     *
     * @param {string} color1 - The base color (any Qt.color-compatible string).
     * @param {string} color2 - The color to take hue from.
     * @returns {Qt.rgba} The resulting color.
     */
    function colorWithHueOf(color1, color2) {
        var c1 = Qt.color(color1);
        var c2 = Qt.color(color2);

        // Qt.color hsvHue/hsvSaturation/hsvValue/alpha return 0-1
        var hue = c2.hsvHue;
        var sat = c1.hsvSaturation;
        var val = c1.hsvValue;
        var alpha = c1.a;

        return Qt.hsva(hue, sat, val, alpha);
    }

    /**
     * Returns a color with the saturation of color2 and the hue/value/alpha of color1.
     *
     * @param {string} color1 - The base color (any Qt.color-compatible string).
     * @param {string} color2 - The color to take saturation from.
     * @returns {Qt.rgba} The resulting color.
     */
    function colorWithSaturationOf(color1, color2) {
        var c1 = Qt.color(color1);
        var c2 = Qt.color(color2);

        var hue = c1.hsvHue;
        var sat = c2.hsvSaturation;
        var val = c1.hsvValue;
        var alpha = c1.a;

        return Qt.hsva(hue, sat, val, alpha);
    }

    /**
     * Returns a color with the given lightness and the hue, saturation, and alpha of the input color (using HSL).
     *
     * @param {string} color - The base color (any Qt.color-compatible string).
     * @param {number} lightness - The lightness value to use (0-1).
     * @returns {Qt.rgba} The resulting color.
     */
    function colorWithLightness(color, lightness) {
        var c = Qt.color(color);
        return Qt.hsla(c.hslHue, c.hslSaturation, lightness, c.a);
    }

    /**
     * Returns a color with the lightness of color2 and the hue, saturation, and alpha of color1 (using HSL).
     *
     * @param {string} color1 - The base color (any Qt.color-compatible string).
     * @param {string} color2 - The color to take lightness from.
     * @returns {Qt.rgba} The resulting color.
     */
    function colorWithLightnessOf(color1, color2) {
        var c2 = Qt.color(color2);
        return colorWithLightness(color1, c2.hslLightness);
    }

    /**
     * Adapts color1 to the accent (hue and saturation) of color2 using HSL, keeping lightness and alpha from color1.
     *
     * @param {string} color1 - The base color (any Qt.color-compatible string).
     * @param {string} color2 - The accent color.
     * @returns {Qt.rgba} The resulting color.
     */
    function adaptToAccent(color1, color2) {
        var c1 = Qt.color(color1);
        var c2 = Qt.color(color2);

        var hue = c2.hslHue;
        var sat = c2.hslSaturation;
        var light = c1.hslLightness;
        var alpha = c1.a;

        return Qt.hsla(hue, sat, light, alpha);
    }

    /**
     * Mixes two colors by a given percentage.
     *
     * @param {string} color1 - The first color (any Qt.color-compatible string).
     * @param {string} color2 - The second color.
     * @param {number} percentage - The mix ratio (0-1). 1 = all color1, 0 = all color2.
     * @returns {Qt.rgba} The resulting mixed color.
     */
    function mix(color1, color2, percentage = 0.5) {
        var c1 = Qt.color(color1);
        var c2 = Qt.color(color2);
        return Qt.rgba(percentage * c1.r + (1 - percentage) * c2.r, percentage * c1.g + (1 - percentage) * c2.g, percentage * c1.b + (1 - percentage) * c2.b, percentage * c1.a + (1 - percentage) * c2.a);
    }

    /**
     * Transparentizes a color by a given percentage.
     *
     * @param {string} color - The color (any Qt.color-compatible string).
     * @param {number} percentage - The amount to transparentize (0-1).
     * @returns {Qt.rgba} The resulting color.
     */
    function transparentize(color, percentage = 1) {
        var c = Qt.color(color);
        return Qt.rgba(c.r, c.g, c.b, c.a * (1 - percentage));
    }

    /**
     * Sets the alpha channel of a color.
     *
     * @param {string} color - The base color (any Qt.color-compatible string).
     * @param {number} alpha - The desired alpha (0-1).
     * @returns {Qt.rgba} The resulting color with applied alpha.
     */
    function applyAlpha(color, alpha) {
        var c = Qt.color(color);
        var a = Math.max(0, Math.min(1, alpha));
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    /**
     * WCAG relative luminance in [0, 1].
     */
    function relativeLuminance(color) {
        let c = Qt.color(color);
        let r = c.r <= 0.03928 ? c.r / 12.92 : Math.pow((c.r + 0.055) / 1.055, 2.4);
        let g = c.g <= 0.03928 ? c.g / 12.92 : Math.pow((c.g + 0.055) / 1.055, 2.4);
        let b = c.b <= 0.03928 ? c.b / 12.92 : Math.pow((c.b + 0.055) / 1.055, 2.4);
        return 0.2126 * r + 0.7152 * g + 0.0722 * b;
    }

    /**
     * WCAG contrast ratio between two colors (1..21).
     */
    function contrastRatio(foreground, background) {
        const a = relativeLuminance(foreground);
        const b = relativeLuminance(background);
        return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
    }

    /**
     * Returns high-contrast text color (#FFFFFF or #000000) for a given background color.
     */
    function getContrastingTextColor(bgColor) {
        return relativeLuminance(bgColor) < 0.5 ? "#FFFFFF" : "#000000";
    }

    /**
     * Returns true if the color is considered "dark" (hslLightness < 0.5).
     *
     * @param {string} color - The color to check (any Qt.color-compatible string).
     * @returns {boolean} True if dark, false otherwise.
     */
    function isDark(color) {
        var c = Qt.color(color);
        return c.hslLightness < 0.5;
    }

    /**
     * Clamps a value to the inclusive range [0, 1].
     *
     * @param {number} x - The value to clamp.
     * @returns {number} The clamped value in the range [0, 1].
     */
    function clamp01(x) {
        return Math.min(1, Math.max(0, x));
    }

    /**
     * Solves for the solid overlay color that, when composited over a base color
     * with a given opacity, yields the target color.
     *
     * The compositing equation is:
     *   result = overlay * overlayOpacity + base * (1 - overlayOpacity)
     *
     * This function algebraically inverts that equation per channel.
     *
     * @param {Qt.rgba} baseColor - The base (background) color.
     * @param {Qt.rgba} targetColor - The resulting color after compositing.
     * @param {number} overlayOpacity - The overlay opacity (0-1).
     * @returns {Qt.rgba} The solved overlay color
     */
    function solveOverlayColor(baseColor, targetColor, overlayOpacity) {
        const bc = Qt.color(baseColor);
        const tc = Qt.color(targetColor);
        let invA = 1.0 - overlayOpacity;

        let r = (tc.r - bc.r * invA) / overlayOpacity;
        let g = (tc.g - bc.g * invA) / overlayOpacity;
        let b = (tc.b - bc.b * invA) / overlayOpacity;

        return Qt.rgba(clamp01(r), clamp01(g), clamp01(b), overlayOpacity);
    }

    /**
     * Boosts saturation (HSL approximation of HCT chroma boost) while keeping hue, lightness, and alpha.
     * Useful for pure QML/JS `scheme-intense` palette enhancement without external Python dependencies.
     */
    function boostChroma(color, factor = 1.5, maxSat = 0.85) {
        const c = Qt.color(color);
        const h = c.hslHue < 0 ? 0 : c.hslHue;
        const s = clamp01(Math.min(maxSat, c.hslSaturation * factor));
        return Qt.hsla(h, s, c.hslLightness, c.a);
    }

    /**
     * Formats a Qt color as lowercase #rrggbb.
     */
    function toHex(color) {
        const c = Qt.color(color);
        const ch = v => Math.round(clamp01(v) * 255).toString(16).padStart(2, "0");
        return `#${ch(c.r)}${ch(c.g)}${ch(c.b)}`;
    }

    /**
     * Derives a Material 3 accent role family around an exact picked hex color using pure HSL tones.
     * Matches the role shape produced by matugen / ii-p3drovfx's color_overrides.py.
     */
    function deriveRoleFamily(role, hexColor, dark = true) {
        const c = Qt.color(hexColor);
        const hue = c.hslHue < 0 ? 0 : c.hslHue;
        const sat = c.hslSaturation;
        const exact = root.toHex(c);
        const tone = (l, s = sat) => root.toHex(Qt.hsla(hue, clamp01(s), clamp01(l), 1));
        const cap = role.charAt(0).toUpperCase() + role.slice(1);
        const onColor = c.hslLightness >= 0.55 ? tone(0.10, sat) : tone(0.98, Math.min(sat, 0.35));

        const out = {};
        out[`m3${role}`] = exact;
        out[`m3on${cap}`] = onColor;
        out[`m3${role}Container`] = tone(dark ? 0.28 : 0.88, Math.min(sat, 0.85));
        out[`m3on${cap}Container`] = tone(dark ? 0.90 : 0.12, Math.min(sat, 0.85));
        out[`m3${role}Fixed`] = tone(0.88, Math.min(sat, 0.85));
        out[`m3${role}FixedDim`] = tone(0.78, Math.min(sat, 0.85));
        out[`m3on${cap}Fixed`] = tone(0.12, Math.min(sat, 0.85));
        out[`m3on${cap}FixedVariant`] = tone(0.28, Math.min(sat, 0.85));
        if (role === "primary") {
            out.m3surfaceTint = exact;
            out.m3inversePrimary = tone(dark ? 0.42 : 0.78, Math.min(sat, 0.85));
        }
        return out;
    }

    /**
     * Derives the neutral M3 surface ladder around an exact picked surface hex color.
     */
    function deriveSurfaceLadder(hexColor) {
        const c = Qt.color(hexColor);
        const hue = c.hslHue < 0 ? 0 : c.hslHue;
        const sat = c.hslSaturation;
        const base = c.hslLightness;
        const dark = base < 0.5;
        const exact = root.toHex(c);
        const n = l => root.toHex(Qt.hsla(hue, clamp01(sat), clamp01(l), 1));
        const v = l => root.toHex(Qt.hsla(hue, clamp01(sat + 0.04), clamp01(l), 1));

        if (dark) {
            return {
                m3surface: exact,
                m3background: exact,
                m3surfaceDim: exact,
                m3surfaceContainerLowest: n(base - 0.02),
                m3surfaceContainerLow: n(base + 0.03),
                m3surfaceContainer: n(base + 0.05),
                m3surfaceContainerHigh: n(base + 0.09),
                m3surfaceContainerHighest: n(base + 0.13),
                m3surfaceBright: n(base + 0.15),
                m3onSurface: n(0.90),
                m3onBackground: n(0.90),
                m3onSurfaceVariant: v(0.78),
                m3outline: v(0.58),
                m3outlineVariant: v(base + 0.18),
                m3surfaceVariant: v(base + 0.18),
                m3inverseSurface: n(0.90),
                m3inverseOnSurface: n(0.20),
            };
        }
        return {
            m3surface: exact,
            m3background: exact,
            m3surfaceDim: n(base - 0.09),
            m3surfaceContainerLowest: n(base + 0.02),
            m3surfaceContainerLow: n(base - 0.02),
            m3surfaceContainer: n(base - 0.04),
            m3surfaceContainerHigh: n(base - 0.06),
            m3surfaceContainerHighest: n(base - 0.08),
            m3surfaceBright: exact,
            m3onSurface: n(0.12),
            m3onBackground: n(0.12),
            m3onSurfaceVariant: v(0.30),
            m3outline: v(0.50),
            m3outlineVariant: v(base - 0.14),
            m3surfaceVariant: v(base - 0.08),
            m3inverseSurface: n(0.20),
            m3inverseOnSurface: n(0.94),
        };
    }
}
