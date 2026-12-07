import 'package:flutter/animation.dart';

/// Timing of the desktop app's Control Center (`crates/rh-node-app/src/ui/motion.rs`), all ease-out.
const motionFast = Duration(milliseconds: 120); // hover and press tints
const motionState = Duration(milliseconds: 180); // toggles, tab colour
const motionPanel = Duration(milliseconds: 220); // entries, panels, the marker
const motionData = Duration(milliseconds: 480); // numbers, meters, bars: a jump reads as growth, not a flicker

/// `cubic-bezier(0.2, 0, 0, 1)`.
const easeOut = Cubic(0.2, 0, 0, 1);

/// How far a panel travels while it fades in.
const entryShift = 4.0;
