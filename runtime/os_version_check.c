// Availability-check builtins that clang emits for `@available` / `#available`. On macOS they come from
// compiler-rt's libclang_rt.osx.a, which the Linux Swift toolchain doesn't ship, so the cross-built runtime
// links this implementation instead. It compares against the OS version Darling reports in kern.osproductversion.
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/sysctl.h>

#define PLATFORM_MACOS 1

static uint32_t os_major, os_minor, os_subminor;
static pthread_once_t os_version_once = PTHREAD_ONCE_INIT;

static void read_os_version(void) {
	char buf[32];
	size_t len = sizeof(buf);
	if (sysctlbyname("kern.osproductversion", buf, &len, NULL, 0) != 0)
		return;
	buf[sizeof(buf) - 1] = '\0';
	unsigned major = 0, minor = 0, subminor = 0;
	sscanf(buf, "%u.%u.%u", &major, &minor, &subminor);
	os_major = major;
	os_minor = minor;
	os_subminor = subminor;
}

static int32_t version_at_least(uint32_t major, uint32_t minor, uint32_t subminor) {
	pthread_once(&os_version_once, read_os_version);
	if (os_major != major)
		return os_major > major;
	if (os_minor != minor)
		return os_minor > minor;
	return os_subminor >= subminor;
}

int32_t __isPlatformVersionAtLeast(uint32_t platform, uint32_t major, uint32_t minor, uint32_t subminor) {
	// Only macOS runs under Darling; checks for other platforms are false.
	return platform == PLATFORM_MACOS && version_at_least(major, minor, subminor);
}

int32_t __isPlatformOrVariantPlatformVersionAtLeast(uint32_t platform, uint32_t major, uint32_t minor,
		uint32_t subminor, uint32_t platform2, uint32_t major2, uint32_t minor2, uint32_t subminor2) {
	if (platform == PLATFORM_MACOS)
		return version_at_least(major, minor, subminor);
	if (platform2 == PLATFORM_MACOS)
		return version_at_least(major2, minor2, subminor2);
	return 0;
}
