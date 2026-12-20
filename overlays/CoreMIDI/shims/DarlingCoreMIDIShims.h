// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

// The CoreMIDI packet and event-list structures, written for Darling from the layouts the macOS CoreMIDI
// swiftinterface and Apple's public CoreMIDI documentation describe (struct field names, types and the 4-byte
// packing). Darling's CoreMIDI headers declare neither them nor a Clang module, so this header is the module `CoreMIDI`
// (see module.modulemap): the types below plus Darling's umbrella header. Drop it once the framework ships a module map
// that declares the same types (two definitions would clash).
#ifndef DARLING_COREMIDI_SHIMS_H
#define DARLING_COREMIDI_SHIMS_H

#include <CoreFoundation/CoreFoundation.h>
#import <CoreMIDI/CoreMIDI.h>

CF_ASSUME_NONNULL_BEGIN

typedef UInt64 MIDITimeStamp;

typedef CF_ENUM(SInt32, MIDIProtocolID) {
	kMIDIProtocol_1_0 = 1,
	kMIDIProtocol_2_0 = 2,
};

// Variable-length records: packet and event arrays are walked by pointer, never indexed.
#pragma pack(push, 4)

struct MIDIPacket {
	MIDITimeStamp timeStamp;
	UInt16 length;
	UInt8 data[256];
};
typedef struct MIDIPacket MIDIPacket;

struct MIDIPacketList {
	UInt32 numPackets;
	MIDIPacket packet[1];
};
typedef struct MIDIPacketList MIDIPacketList;

struct MIDIEventPacket {
	MIDITimeStamp timeStamp;
	UInt32 wordCount;
	UInt32 words[64];
};
typedef struct MIDIEventPacket MIDIEventPacket;

struct MIDIEventList {
	MIDIProtocolID protocol;
	UInt32 numPackets;
	MIDIEventPacket packet[1];
};
typedef struct MIDIEventList MIDIEventList;

#pragma pack(pop)

CF_ASSUME_NONNULL_END

#endif
