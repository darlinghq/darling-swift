// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

// Darling's CoreMIDI headers declare the packet and event-list structures, MIDIProtocolID and MIDITimeStamp
// (MIDIServices.h, darlinghq/darling#4484) but no Clang module, so this header is the module `CoreMIDI`
// (see module.modulemap): Darling's umbrella header, with no declarations of its own (a second definition would clash).
#ifndef DARLING_COREMIDI_SHIMS_H
#define DARLING_COREMIDI_SHIMS_H

#include <CoreFoundation/CoreFoundation.h>
#import <CoreMIDI/CoreMIDI.h>

#endif
