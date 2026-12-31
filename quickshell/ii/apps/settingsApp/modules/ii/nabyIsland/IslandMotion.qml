pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common

/**
 * Velocity-preserving spring motion tokens for NabyIsland.
 * Adapted from ii-p3drovfx's IslandMotion.qml for ii-windows (no dynamicIsland
 * config dependency; scales via Appearance.animationScale and respects Game Mode).
 * Instantiated directly inside NabyIsland.qml so no qmldir registration is needed.
 */
QtObject {
    id: root

    readonly property real mass: Math.max(0.35, Appearance.animationScale > 0 ? Appearance.animationScale : 1.0)
    readonly property bool reduced: Appearance.reducedMotion

    // Morph: a surface changing size or shape in place.
    readonly property QtObject morph: QtObject {
        readonly property real spring: 4.2
        readonly property real damping: 0.30
        readonly property real epsilon: 0.25
    }

    // Push: a neighbour making room.
    readonly property QtObject push: QtObject {
        readonly property real spring: 3.6
        readonly property real damping: 0.26
        readonly property real epsilon: 0.25
    }

    // Detach: a satellite separating from the centre.
    readonly property QtObject detach: QtObject {
        readonly property real spring: 3.0
        readonly property real damping: 0.22
        readonly property real epsilon: 0.25
    }

    // Settle: growing into a large surface (expanded panel). Tighter damping.
    readonly property QtObject settle: QtObject {
        readonly property real spring: 5.0
        readonly property real damping: 0.42
        readonly property real epsilon: 0.25
    }
}
