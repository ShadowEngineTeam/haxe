/* Run it in this folder, or with the path of it. It leaves good.cppia to compare with the one of the haxe program. */
#include "../libhaxe.h"

#include <stdio.h>
#include <string.h>
#ifdef _WIN32
#include <direct.h>
#define chdir _chdir
#else
#include <unistd.h>
#endif

static int failed = 0;

static void check(const char *hxml, int works, const char *message)
{
	char *messages = NULL;
	int result = haxe_compile(hxml, &messages);
	int fine = result == works && messages != NULL && strstr(messages, message) != NULL;
	printf("%s: %s\n%s\n", fine ? "OK" : "FAILED", hxml, messages != NULL ? messages : "no messages");
	if (!fine)
		failed = 1;
	haxe_free(messages);
}

int main(int argc, char **argv)
{
	const char *good = "--class-path good\nMain\n-D project=good\n--cppia good.cppia";
	const char *broken = "--class-path broken\nMain\n-D project=broken\n--cppia broken.cppia";

	if (argc > 1 && chdir(argv[1]) != 0)
		return 2;

	haxe_init();
	check(good, 1, "");
	check(broken, 0, "broken/Main.hx:5: characters 3-27 : String should be Int");
	check(good, 1, "");
	check("--class-path missing\nMain\n--cppia missing.cppia", 0, "Type not found : Main");
	/* What editors ask, with code that isn't saved */
	check("--class-path good\nMain\n--no-output\n--cppia none.cppia\n--display "
		"{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"display/completion\",\"params\":{\"file\":\"good/Main.hx\",\"offset\":59,"
		"\"wasAutoTriggered\":true,\"contents\":\"class Main { static function main() { var text = \\\"a\\\"; text. } }\"}}", 1, "toUpperCase");
	return failed;
}
