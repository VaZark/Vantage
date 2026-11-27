/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

import "constants.js" as Constants

// Use as `transform: TransitionSlide { element: "strip"; edge: placement; distance: height }`.
// Moves the item in from `edge` according to the Transition style (see Transitions.js).
Translate {
    property string element
    property int edge: Constants.Placement.Top
    property real distance: 0

    x: effect.transitions.offsetX(element, edge, distance)
    y: effect.transitions.offsetY(element, edge, distance)
}
