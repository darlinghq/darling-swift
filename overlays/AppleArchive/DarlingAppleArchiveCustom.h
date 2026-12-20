/* SPDX-License-Identifier: Apache-2.0 */
/* Copyright (C) 2026 Lubos Dolezel */

#ifndef DARLING_APPLEARCHIVE_CUSTOM_H
#define DARLING_APPLEARCHIVE_CUSTOM_H

#include <AppleArchive/AppleArchive.h>
#include <stdbool.h>

/*
 * Streams implemented in Swift (ArchiveByteStream.customStream, ArchiveStream.customStream, encode streams).
 * Darling's libAppleArchive dispatches every stream through the operations table at the start of its stream
 * struct; these are layout-compatible views of struct AAByteStream_impl and struct AAArchiveStream_impl
 * (src/libAppleArchive/byte_stream.h and archive_stream.h) with the Swift context appended. Keep them in step.
 */

struct DarlingByteStreamOps {
	ssize_t (*read)(AAByteStream, void *, size_t);
	ssize_t (*pread)(AAByteStream, void *, size_t, off_t);
	ssize_t (*write)(AAByteStream, const void *, size_t);
	ssize_t (*pwrite)(AAByteStream, const void *, size_t, off_t);
	off_t (*seek)(AAByteStream, off_t, int);
	int (*close)(AAByteStream);
};

struct DarlingByteStream {
	const struct DarlingByteStreamOps *ops;
	bool cancelled;
	void *context;
};

struct DarlingArchiveStreamOps {
	int (*read_header)(AAArchiveStream, AAHeader *);
	int (*read_blob)(AAArchiveStream, AAFieldKey, void *, size_t);
	int (*write_header)(AAArchiveStream, AAHeader);
	int (*write_blob)(AAArchiveStream, AAFieldKey, const void *, size_t);
	int (*close)(AAArchiveStream);
};

struct DarlingArchiveStream {
	const struct DarlingArchiveStreamOps *ops;
	int error;
	bool cancelled;
	void *context;
};

#endif
