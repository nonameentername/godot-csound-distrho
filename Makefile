UBUNTU_IMAGE ?= ghcr.io/nonameentername/csound-distrho-ubuntu:v1
MINGW_IMAGE ?= ghcr.io/nonameentername/csound-distrho-mingw:v1
OSXCROSS_IMAGE ?= ghcr.io/nonameentername/csound-distrho-osxcross:v1
CSOUND_DISTRHO_VERSION ?= v0.1.0-beta.1

SHELL_COMMAND = bash

.PHONY: all ubuntu ubuntu-debug ubuntu-release mingw mingw-debug mingw-release osxcross osxcross-debug osxcross-release download-templates format clean

ubuntu: ubuntu-debug ubuntu-release

ubuntu-debug:
	docker run --rm -v ${CURDIR}:${CURDIR} -w ${CURDIR} $(UBUNTU_IMAGE) ./platform/ubuntu/build_debug.sh

ubuntu-release:
	docker run --rm -v ${CURDIR}:${CURDIR} -w ${CURDIR} $(UBUNTU_IMAGE) ./platform/ubuntu/build_release.sh

mingw: mingw-debug mingw-release

mingw-debug:
	docker run --rm -v ${CURDIR}:${CURDIR} -w ${CURDIR} $(MINGW_IMAGE) ./platform/mingw/build_debug.sh

mingw-release:
	docker run --rm -v ${CURDIR}:${CURDIR} -w ${CURDIR} $(MINGW_IMAGE) ./platform/mingw/build_release.sh

osxcross: osxcross-debug osxcross-release

osxcross-debug:
	docker run --rm -v ${CURDIR}:${CURDIR} -w ${CURDIR} $(OSXCROSS_IMAGE) ./platform/osxcross/build_debug.sh

osxcross-release:
	docker run --rm -v ${CURDIR}:${CURDIR} -w ${CURDIR} $(OSXCROSS_IMAGE) ./platform/osxcross/build_release.sh

download-templates:
	CSOUND_DISTRHO_VERSION=$(CSOUND_DISTRHO_VERSION) ./scripts/download_templates.sh

all: download-templates ubuntu mingw osxcross

format:
	clang-format -i include/*.h src/*.cpp src/*.h

clean:
	rm -rf build addons/csound_distrho/bin addons/csound_distrho/templates
