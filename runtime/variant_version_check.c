/*
 * Copyright (C) 2026 Lubos Dolezel
 *
 * The compiler calls this function for an #available check in code that can run in macOS and in Catalyst processes.
 * It is in the runtime library of the Swift toolchain for Darwin; Darling's clang_rt_osx has the function for one
 * platform only.
 */
#include <stdbool.h>
#include <stdint.h>

struct build_version {
	uint32_t platform;
	uint32_t version;
};

/* libSystem: whether the system is at least the one of the versions that is for the platform of the process. */
extern bool _availability_version_check(uint32_t count, const struct build_version *versions);

static struct build_version make(uint32_t platform, uint32_t major, uint32_t minor, uint32_t subminor)
{
	return (struct build_version) { platform, (major & 0xffff) << 16 | (minor & 0xff) << 8 | (subminor & 0xff) };
}

__attribute__((visibility("hidden")))
int32_t __isPlatformOrVariantPlatformVersionAtLeast(uint32_t platform, uint32_t major, uint32_t minor,
	uint32_t subminor, uint32_t platform2, uint32_t major2, uint32_t minor2, uint32_t subminor2)
{
	const struct build_version versions[] = {
		make(platform, major, minor, subminor),
		make(platform2, major2, minor2, subminor2),
	};
	return _availability_version_check(2, versions);
}
