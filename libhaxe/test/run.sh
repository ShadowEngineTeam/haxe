#!/bin/bash
# Tests libhaxe/out/libhaxe.a against the haxe program in the main folder.
set -e
cd "$(dirname "$0")"
export HAXE_STD_PATH="${HAXE_STD_PATH:-$PWD/../../std}"

case "$(uname -s)" in
	MINGW*|MSYS*|UCRT*) libraries="-static -lws2_32 -lcrypt32 -lbcrypt -liphlpapi -luserenv -lpsapi -ldbghelp -lole32 -lshell32 -lversion" ;;
	*) libraries="-lm -ldl -lpthread" ;;
esac

${CC:-gcc} test.c ../out/libhaxe.a $libraries -o test.exe
./test.exe
mv good.cppia library.cppia
../../haxe --class-path good Main -D project=good --cppia good.cppia
cmp good.cppia library.cppia
echo "Same file as the haxe program"
