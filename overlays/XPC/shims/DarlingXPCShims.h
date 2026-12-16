// Private C declarations for Darling's XPC Swift overlay: functions libxpc exports that
// Darling's public headers don't declare.
#ifndef DARLING_XPC_SHIMS_H
#define DARLING_XPC_SHIMS_H

#include <xpc/xpc.h>

extern xpc_object_t _Nullable xpc_copy(xpc_object_t _Nonnull object);

static inline size_t _darling_xpc_array_append_index(void)
{
    return XPC_ARRAY_APPEND;
}

static inline const char * _Nonnull _darling_xpc_error_key_description(void)
{
    return XPC_ERROR_KEY_DESCRIPTION;
}

#endif
