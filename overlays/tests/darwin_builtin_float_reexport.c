// libswiftDarwin re-exports libswift_Builtin_float, as the macOS SDK's libswiftDarwin.tbd declares.
// Prints LOADED, then PASS or FAIL.
#include <dlfcn.h>
#include <stdio.h>

int main(void)
{
	setbuf(stdout, NULL);
	// RTLD_FIRST: search only the library and what it re-exports, not its other dependencies.
	void *swiftDarwin = dlopen("/usr/lib/swift/libswiftDarwin.dylib", RTLD_NOW | RTLD_FIRST);
	if (swiftDarwin == NULL) {
		printf("FAIL: darwin-builtin-float-reexport: %s\n", dlerror());
		return 1;
	}
	Dl_info info;
	// TIOCGWINSZ is defined in libswiftDarwin itself, so this names the file that was loaded.
	void *own = dlsym(swiftDarwin, "$s6Darwin10TIOCGWINSZSuvg");
	if (own != NULL && dladdr(own, &info))
		printf("LOADED: darwin-builtin-float-reexport: %s\n", info.dli_fname);
	if (dlsym(swiftDarwin, "_swift_FORCE_LOAD_$_swift_Builtin_float") == NULL) {
		printf("FAIL: darwin-builtin-float-reexport: symbol not re-exported\n");
		return 1;
	}
	printf("PASS: darwin-builtin-float-reexport\n");
	return 0;
}
