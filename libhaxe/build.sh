#!/bin/bash
# Makes libhaxe/out from libhaxe/sources and tests it. The arguments are for CMake.
# FOLDER is where the library goes in there, named like the ones of the ndlls of lime. FILE is its name when it needs another one.
# BUILD_TARGET is "haxe" when a program can't be linked here.
# TEST_RUNNER is the program that starts the test, or "none" when it can't run here.
set -e
cd "$(dirname "$0")"

rm -rf build out
${CMAKE:-cmake} -S . -B build -DCMAKE_BUILD_TYPE=Release "$@"
cmake --build build --config Release --parallel 4 --target "${BUILD_TARGET:-test}"

mkdir -p "out/lib/$FOLDER"
library=$(find build -maxdepth 2 \( -name libhaxe.a -o -name haxe.lib \) | head -1)
cp "$library" "out/lib/$FOLDER/${FILE:-$(basename "$library")}"
cp libhaxe.h out
ls -lR out

if [ "$TEST_RUNNER" != none ]; then
	test=$(find build -maxdepth 2 -type f \( -name test -o -name test.exe -o -name test.js \) | head -1)
	folder=$PWD/test
	std=${HAXE_STD_PATH:-$PWD/../std}
	if command -v cygpath > /dev/null; then
		folder=$(cygpath -m "$folder")
		std=$(cygpath -m "$std")
	fi
	HAXE_STD_PATH=$std SIMCTL_CHILD_HAXE_STD_PATH=$std $TEST_RUNNER "$PWD/$test" "$folder"
	cmp test/good.cppia sources/good.cppia
	echo "Same file as the haxe program"
fi
