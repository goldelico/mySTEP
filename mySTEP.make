#!/usr/bin/make -f
#
# FIXME: the current directory must be the one that contains the .qcodeproj
#
# easy call: DEPLOY=true RUN=true DEBIAN_RELEASES=stretch DEBIAN_ARCHITECTURES=armhf ./AppKit.qcodeproj
#
ifeq (nil,null)   ## this is to allow for the following text without special comment character considerations
#
# This file is part of mySTEP
#
# You should not edit this file as it affects all projects you will compile!
#
# Copyright, H. Nikolaus Schaller <hns@computer.org>, 2003-2026
# This document is licenced using LGPL
#
# Requires Xcode 3.2 or later
# and XQuartz incl. X11 SDK
#
# To use this makefile in Xcode with Xtoolchain:
#
#  1. create a project.qcodeproj file
#  2. open through QuantumCode and edit the project definitions
#  3. open the Xcode project
#  4. select the intended target in the Targets group
#  5. select from the menu Build/New Build Phase/New Shell Script Build Phase
#  6. select the "Shell Script Files" phase in the target
#  7. open the information (i) or (Apple-I)
#  8. add the following code into the "Script" area
#     cd path-to qcodeproj; ./project.qcodeproj
#  9. Build the project (either in deployment or development mode)
#
# environment Variable dependencies
#  Entries marked with * should be defined in the .qcodeproj
#  Entries marked with + should be defined by the caller of the .qcodeproj
#  Entries with () are optional
#  Entries with - should not be set
#
#  general setup
#   (*) QuantumSTEP - root of QuantumSTEP - default: /usr/local/QuantumSTEP
#   (-) QUIET - optional prefix "@" to make some commands quiet
QUIET=@
#  sources (input)
#   * SOURCES
#   (*) INCLUDES
#   (*) CFLAGS
#   (+) PROFILING - default: no
#   (*) FRAMEWORKS
#   (*) LIBS
#  compile control
#   (+) NOCOMPILE - default: no
#   (+) BUILT_PRODUCTS_DIR - default: build/Deployment
#   (+) TARGET_BUILD_DIR - default: build/Deployment
#   (+) RECURSIVE - build subprojects first ("true", "no") - default: no
#   (+) BUILD_FOR_DEPLOYMENT - default: no
#   (+) OPTIMIZE - optimize level - default: s
#   (+) INSPECT - save .i and .S intermediate steps - default: no
#   (+) BUILD_STYLE - default: ?
#   (+) GCC_OPTIMIZATION_LEVEL - default: ?
#   (+) BUILD_DOCUMENTATION - default: no
#   (+) DEBIAN_ARCHITECTURES - default: all if SOURCES is empty, else x86-64-apple armel armhf arm64 i386 mipsel riscv64
#   (-) DEBIAN_ARCH - used internally
#	(+) DEBIAN_RELEASES - default: staging (= all releases)
#   (+) DEBIAN_RELEASE - used internally the release to build for (modifies compiler, libs and staging for result)- default: staging
#  bundle definitions (output)
#   * PROJECT_NAME
#   (*) PRODUCT_NAME - the product name (if "All", then PROJECT_NAME is taken)
#   (*) PRODUCT_BUNDLE_IDENTIFIER
#   * WRAPPER_EXTENSION
#   (*) FRAMEWORK_VERSION - default: A
#   (*) CURRENT_PROJECT_VERSION - default: 1.0.0
#   - EXECUTABLE_NAME - (if "All", then PRODUCT_NAME is taken)
#   - TRIPLE - the architecture triple to use
#  Debian packaging (postprocess 1)
#   * DEBIAN_PACKAGE_NAME - default: quantumstep-$PRODUCT_NAME-$WRAPPER-extension (note: _ are converted to -)
#   - DEBIAN_PACKAGE_VERSION - defult: current date/time
#   (+) DEBDIST - where to store the binary-arch files - default: $QuantumSTEP/System/Installation/Debian/dists/$(DEBIAN_RELEASE)/main
#   (*) DEBIAN_DEPENDS - e.g. quantumstep-cocoa-framework
#   (*) DEBIAN_RECOMMENDS - e.g. quantumstep-cocoa-framework
#   (*) DEBIAN_CONFLICTS -
#   (*) DEBIAN_REPLACES - e.g. linux-libc-dev
#   (*) DEBIAN_PROVIDES -
#   (*) DEBIAN_HOMEPAGE - www.quantum-step.com
#   (*) DEBIAN_DESCRIPTION - a description text
#   (*) DEBIAN_MAINTAINER
#   (*) DEBIAN_SECTION - e.g. contrib/x11 - see https://www.debian.org/doc/debian-policy/ch-archive.html#s-subsections
#   (*) DEBIAN_PRIORITY - e.g. optional
#   (*) DEBIAN_NOPACKAGE - don't build packages
#   (*) FILES - more files to include (e.g. binaries) relative to INSTALL_PATH (deprecated)
#   (*) DATA - more files to include (e.g. binaries) relative to root (deprecated)
#   (*) DEBIAN_RAW_FILES - additional files/directories to be included in debian package
#   (*) DEBIAN_RAW_PREFIX - path prefixed to DEBIAN_RAW_FILES before packing (may be ./) - default:
#   (*) DEBIAN_RAW_SUBDIR - Subdir within sources where we find the raw files - default:
#   (+) OPEN_DEBIAN - if true, open .deb through DebianViewer
#  download and test (postprocess 2)
#   * INSTALL_PATH - install path for compiled SOURCES relative to $QuantumSTEP (or absolute if it starts with //) - default empty
#   - INSTALL - true/false to install local default: true
#   (+) EMBEDDED_ROOT - root on embedded device (default /usr/local/QuantumSTEP)
#   (+) DEPLOY - true/false default: false
#   (+) DEVICE - filter for device to deploy default: "" (meaning all reachable devices)
#   (+) RUN - true/false default: false
#   (+) RUN_CMD - default: run
#
# targets
#   build:		build everything (outer level)
#   build_architectures:	called recursively to compile for a specific debian architecture and release
#   build_deb:				called recursively to pack for a specific debian architecture and release
#   clean:		clears build directory (and optionally in subprojects!)
#   debug:		print all variables

endif

# experimental
# JOBS := -j 13 #  --output-sync=target

# makefile debug hack https://www.cmcrossroads.com/article/tracing-rule-execution-gnu-make

ifeq (yes,no)
OLD_SHELL := $(SHELL)
SHELL = $(warning Building $@)$(OLD_SHELL)
endif

# don't compile for Darwin (but copy/install) if called as build script phase from within Xcode

ifneq ($(XCODE_VERSION_ACTUAL),)
NOCOMPILE:=true
endif

ifeq ($(QuantumSTEP),)
QuantumSTEP := /usr/local/QuantumSTEP
endif
ifeq ($(EMBEDDED_ROOT),)
EMBEDDED_ROOT := $(QuantumSTEP)
endif
ifeq ($(INSTALL),)
INSTALL := true
endif

REALPATH := /opt/local/bin/realpath
HOST_INSTALL_PATH := $(shell $(REALPATH) $(QuantumSTEP)/$(INSTALL_PATH) || echo $(QuantumSTEP)/$(INSTALL_PATH))
# prefix by $EMBEDDED_ROOT unless $INSTALL_PATH is starting with //
ifneq ($(findstring //,$(INSTALL_PATH)),//)
TARGET_INSTALL_PATH := $(EMBEDDED_ROOT)/$(INSTALL_PATH)
else
TARGET_INSTALL_PATH := $(INSTALL_PATH)
endif

.PHONY:	clean debug build prepare_temp_files build_deb build_architectures build_subprojects build_doxy build_sh install_local deploy_remote launch_remote bundle headers resources

ifeq ($(PRODUCT_NAME),All)
# Xcode aggregate target
PRODUCT_NAME := $(PROJECT_NAME)
endif

ifeq ($(PRODUCT_BUNDLE_IDENTIFIER),All)
PRODUCT_BUNDLE_IDENTIFIER := org.quantumstep.$(PRODUCT_NAME)
endif

# configure Embedded System if undefined

TOOLCHAIN_FALLBACK := 8-Jessie
DEBIAN_RELEASE_FALLBACK := jessie
TOOLCHAIN_FALLBACK := 9-Stretch
DEBIAN_RELEASE_FALLBACK := stretch
ifeq ($(TRIPLE),riscv64-linux-gnu)
TOOLCHAIN_FALLBACK := 10-Buster
DEBIAN_RELEASE_FALLBACK := buster
endif

SORT_V := /opt/local/bin/gsort -V

DEBIAN_RELEASE_TRANSLATED=${shell case "$(DEBIAN_RELEASE)" in \
	( etch ) echo "4-Etch";; \
	( lenny ) echo "5-Lenny";; \
	( squeeze ) echo "6-Squeeze";; \
	( wheezy ) echo "7-Wheezy";; \
	( jessie ) echo "8-Jessie";; \
	( stretch ) echo "9-Stretch";; \
	( buster ) echo "10-Buster";; \
	( bullseye ) echo "11-Bullseye";; \
	( bookworm ) echo "12-Bookworm";; \
	( trixie ) echo "13-Trixie";; \
	( forky ) echo "14-Forky";; \
	( duke ) echo "15-Duke";; \
	( emerald ) echo "16-Emerald?";; \
	( darwin23 ) echo "14-Sonoma";; \
	( darwin24 ) echo "15-Sequoia";; \
	( darwin26 ) echo "26-Tahoe";; \
	( * ) ( cd $(QuantumSTEP)/System/Library/Frameworks/System.framework/Versions/$(MACHTYPE) && ls -1d [1-9]*-*/$(DEBIAN_ARCH)/usr/bin/$(TRIPLE)-gcc 2>/dev/null | cut -d / -f 1 | $(SORT_V) | tail -1);; \
	esac;}

DEBIAN_RELEASE_FALLBACK := $(shell echo $(DEBIAN_RELEASE_TRANSLATED) | cut -d - -f 2 | tr [A-Z] [a-z])

DOWNLOAD_TOOL := $(QuantumSTEP)/usr/bin/qsrsh
XHOST_TOOL := /opt/X11/bin/xhost
DPKG := $(shell sh -c 'PATH=$$PATH:/usr/local/QuantumSTEP/usr/bin; which dpkg')

ifeq ($(DEBIAN_PACKAGE_NAME),)
ifeq ($(WRAPPER_EXTENSION),)
DEBIAN_PACKAGE_NAME := QuantumSTEP-$(PRODUCT_NAME)
else
DEBIAN_PACKAGE_NAME := QuantumSTEP-$(PRODUCT_NAME)-$(WRAPPER_EXTENSION)
endif
endif
DEBIAN_PACKAGE_NAME := $(shell echo $(DEBIAN_PACKAGE_NAME) | tr '_' '-' | tr "[:upper:]" "[:lower:]")
ifeq ($(shell echo "$(DEBIAN_PACKAGE_NAME)" | grep -E "^[-+.a-z0-9]+$$"),)
  $(error ERROR: $(DEBIAN_PACKAGE_NAME) contains invalid characters. Only a-z and 0-9 and + - or . are allowed.)
endif

ifneq ($(strip $(OBJCSRCS)),)	# any objective C source

ifeq ($(DEBIAN_DESCRIPTION),)
DEBIAN_DESCRIPTION := part of QuantumSTEP Desktop/Palmtop Environment
endif
ifeq ($(DEPENDS),)
DEPENDS := quantumstep-cocoa-framework
endif
ifeq ($(DEBIAN_HOMEPAGE),)
DEBIAN_HOMEPAGE := www.quantum-step.com
endif
endif

ifneq ($(strip $(PHPSRCS)),)	# any PHP source
ifeq ($(DEBIAN_DESCRIPTION),)
DEBIAN_DESCRIPTION := part of QuantumSTEP Cloud
endif
endif

ifeq ($(DEBIAN_DESCRIPTION),)
DEBIAN_DESCRIPTION := built by mySTEP
endif
ifeq ($(DEBIAN_MAINTAINER),)
DEBIAN_MAINTAINER := info <info@goldelico.com>
endif
ifeq ($(DEBIAN_SECTION),)
# contrib/x11?
DEBIAN_SECTION := x11
endif
ifeq ($(DEBIAN_PRIORITY),)
DEBIAN_PRIORITY := optional
endif
ifeq ($(DEBIAN_PACKAGE_VERSION),)
# ?= does not work here...
DEBIAN_PACKAGE_VERSION := 0.$(shell date '+%Y%m%d%H%M%S' )
endif
ifeq ($(DEBIAN_RELEASE),)
DEBIAN_RELEASE := staging
endif
ifeq ($(DEBIAN_AREA),)
DEBIAN_AREA := $(shell printf '%s\n' "$(DEBIAN_SECTION)" | cut -s -d'/' -f1)
ifeq ($(DEBIAN_AREA),)
DEBIAN_AREA := main
endif
endif
# should be used inside quotes only
ifeq ($(DEBDIST),)
DEBDIST := $(QuantumSTEP)/System/Installation/Debian/dists/$(DEBIAN_RELEASE)/$(DEBIAN_AREA)
endif

ifeq ($(shell uname -s),Darwin)
# running this script for (cross)-compiling on Darwin machine
# DARWIN is used for MACHTYPE and for knowing which release to install on local host
DARWIN := darwin$(shell uname -r | cut -d . -f 1)
# MACHTYPE is used to distiguish xtc cross toolchains
MACHTYPE := $(shell uname -m)-apple-$(DARWIN)

ifeq ($(CROSS_TOOLCHAIN),)
CROSS_TOOLCHAIN := $(QuantumSTEP)/System/Library/Frameworks/System.framework/Versions/$(MACHTYPE)/$(DEBIAN_RELEASE_TRANSLATED)
endif

ifeq ($(findstring -apple,$(TRIPLE)),-apple)
# native compile on Darwin for Darwin
TOOLCHAIN := /usr/bin
SDK := $(shell xcrun --show-sdk-path)
# could make the -arch flags depend on what we find in DEBIAN_ARCHS
CC := MACOSX_DEPLOYMENT_TARGET=10.6 $(TOOLCHAIN)/clang -arch x86_64 -arch arm64
CXX := MACOSX_DEPLOYMENT_TARGET=10.6 $(TOOLCHAIN)/clang -arch x86_64 -arch arm64
OBJCXXFLAGS := -stdlib=libc++ -std=gnu++11 -x objective-c++
LD := $(CC)
AS := $(TOOLCHAIN)/as
NM := $(TOOLCHAIN)/nm
SO := dylib
# define the subdirectory of executables, e.g. Contents/MacOS/executable
T=MacOS
DEFINES += -D__mySTEP__
INCLUDES += -isysroot $(SDK)
# INCLUDES += -I$(SDK)/usr/include/
# INCLUDES += -I/opt/local/include -I/opt/local/include/X11 -I/opt/local/include/freetype2
INCLUDES += -I/opt/local/include
LIBS += -L/opt/local/lib
else ifeq ($(TRIPLE),php)
# besser: php -l & copy
PHP := $(shell which php)
CC := : disabled $(PHP) -l + copy
CXX := $(CC)
# besser: makephar - (shell-funktion?)
LD := : disabled makephar
AS := : disabled
NM := : disabled
SO := phar
T=$(TRIPLE)
PHAR := $(shell which phar)
else
# cross-compile on Darwin
TOOLCHAIN := $(CROSS_TOOLCHAIN)/$(DEBIAN_ARCH)/usr

CC := LANG=C $(TOOLCHAIN)/bin/$(TRIPLE)-gcc
CXX := $(CC)
# CC := clang -march=armv7-a -mfloat-abi=soft -ccc-host-triple $(TRIPLE) -integrated-as --sysroot $(QuantumSTEP) -I$(QuantumSTEP)/include
LD := $(CC) -v -L$(TOOLCHAIN)/$(TRIPLE)/lib -Wl,-rpath-link,$(TOOLCHAIN)/$(TRIPLE)/lib -Wl,-rpath-link,$(TOOLCHAIN)/$(TRIPLE)/lib64
AS := $(TOOLCHAIN)/bin/$(TRIPLE)-as
NM := $(TOOLCHAIN)/bin/$(TRIPLE)-nm
SO := so
T=$(TRIPLE)
DEFINES += -D__mySTEP__
endif	# $(TRIPLE)

DOXYGEN := /Applications/Doxygen.app/Contents/Resources/doxygen
# disable special macOS stuff for tar
TAR := COPY_EXTENDED_ATTRIBUTES_DISABLED=true COPYFILE_DISABLE=true LANG=C /opt/local/bin/gnutar
# IBTOOL := export SWIFT_DEBUG_INFORMATION_FORMAT=dwarf SWIFT_DEBUG_INFORMATION_VERSION=compiler-default; ibtool
IBTOOL := unset SWIFT_DEBUG_INFORMATION_FORMAT SWIFT_DEBUG_INFORMATION_VERSION; ibtool
IBTOOL := ibtool
# we want tar to save root:root and not 0:0 (translated on MacOS)
ROOT := root

else	# not Darwin, but running this script on Linux

ifeq ($(findstring -apple,$(TRIPLE)),-apple)
CC := "can't cross-compile for Darwin on non-Darwin host"
CXX := $(CC)
else ifeq ($(TRIPLE),php)
# besser: php -l & copy
PHP := $(shell which php)
CC := : disabled $(PHP) -l + copy
# besser: makephar - (shell-funktion?)
LD := : disabled makephar
AS := : disabled
NM := : disabled
SO := phar
PHAR := $(shell which phar)
else

# native compiler on Linux resides in /usr
# FIXME: properly handle cross-toolchains on Linux
TOOLCHAIN := /usr

# compile on Linux
DOXYGEN := doxygen
TAR := LANG=C tar
IBTOOL := :
ROOT := root

endif # $(TRIPLE)

endif # Darwin script host

# if we call the makefile not within Xcode
ifeq ($(BUILT_PRODUCTS_DIR),)
BUILT_PRODUCTS_DIR := build/Deployment
endif
ifeq ($(TARGET_BUILD_DIR),)
TARGET_BUILD_DIR := build/Deployment
endif
ifeq ($(DEBIAN_RELEASE),none)
TTT=$(TARGET_BUILD_DIR)/$(TRIPLE)/
else
TTT=$(TARGET_BUILD_DIR)/$(DEBIAN_RELEASE)/$(TRIPLE)/
endif

# define CONTENTS subdirectory as expected by the Foundation library

ifeq ($(EXECUTABLE_NAME),All)
EXECUTABLE_NAME := $(PRODUCT_NAME)
endif
ifeq ($(EXECUTABLE_NAME),)
EXECUTABLE_NAME := $(PRODUCT_NAME)
endif

ifneq ($(findstring -apple,$(TRIPLE)),-apple)
LDFLAGS := $(LDFLAGS) -Wl,--copy-dt-needed-entries
endif
BINARY=

ifeq ($(WRAPPER_EXTENSION),)	# command line tool
	CONTENTS=.
	# shared between all binary tools
	NAME_EXT=bin
	# this keeps the binaries separated for installation/packaging
	PKG=$(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).bin
	EXEC=$(PKG)/$(NAME_EXT)/$(T)

ifeq ($(DEBIAN_RELEASE),none)
	BINARY=$(EXEC)/$(PRODUCT_NAME)
else ifeq ($(DEBIAN_RELEASE),staging)	# generic command line tool
	BINARY=$(EXEC)/$(PRODUCT_NAME)
else	# release specific
	BINARY=$(EXEC)/$(PRODUCT_NAME)-$(DEBIAN_RELEASE)
endif # ($(DEBIAN_RELEASE),none)
	# architecture specific version (only if it does not yet have the prefix)
ifneq (,$(findstring ///System/Library/Frameworks/System.framework/Versions/$(TRIPLE),//$(INSTALL_PATH)))
	INSTALL_PATH := /System/Library/Frameworks/System.framework/Versions/$(TRIPLE)$(INSTALL_PATH)
endif
endif	# ($(WRAPPER_EXTENSION),)	# command line tool

ifeq ($(WRAPPER_EXTENSION),framework)	# framework
	# default to A
	FRAMEWORK_VERSION?=A
	# default to 1.0.0
	CURRENT_PROJECT_VERSION?=1.0.0

	CONTENTS=Versions/Current
	NAME_EXT=$(PRODUCT_NAME).$(WRAPPER_EXTENSION)
	PKG=$(BUILT_PRODUCTS_DIR)
	EXEC=$(PKG)/$(NAME_EXT)/$(CONTENTS)/$(T)

ifeq ($(findstring -apple,$(TRIPLE)),-apple)	# directly on CONTENTS level
	BINARY=$(PKG)/$(NAME_EXT)/$(CONTENTS)/$(EXECUTABLE_NAME)
else ifeq ($(DEBIAN_RELEASE),none)
	BINARY=$(EXEC)/lib$(EXECUTABLE_NAME).$(SO)
else ifeq ($(DEBIAN_RELEASE),staging)	# generic command line tool
	# no short name since we will symlink to it when building debian packages
	BINARY=$(EXEC)/lib$(EXECUTABLE_NAME)-$(DEBIAN_RELEASE).$(SO)
else	# release specific
	BINARY=$(EXEC)/lib$(EXECUTABLE_NAME)-$(DEBIAN_RELEASE).$(SO)
endif	# setting BINARY

#	HEADERS=$(EXEC)/Headers/$(PRODUCT_NAME)
	STDCFLAGS := -I$(EXEC)/../Headers/ $(STDCFLAGS)

ifeq ($(findstring -apple,$(TRIPLE)),-apple)
	LDFLAGS := -dynamiclib -install_name $(HOST_INSTALL_PATH)/$(NAME_EXT)/Versions/Current/$(PRODUCT_NAME) -undefined dynamic_lookup $(LDFLAGS)
else
	LDFLAGS := -shared -Wl,-soname,$(PRODUCT_NAME) $(LDFLAGS)
endif	# ($(findstring -apple,$(TRIPLE)),-apple)
endif	# ($(WRAPPER_EXTENSION),framework)	# framework

ifeq ($(BINARY),)	# not yet defined
	CONTENTS=Contents
	NAME_EXT=$(PRODUCT_NAME).$(WRAPPER_EXTENSION)
	PKG=$(BUILT_PRODUCTS_DIR)
	EXEC=$(PKG)/$(NAME_EXT)/$(CONTENTS)/$(T)

ifeq ($(findstring -apple,$(TRIPLE)),-apple)
	BINARY=$(EXEC)/$(EXECUTABLE_NAME)
else ifeq ($(DEBIAN_RELEASE),staging)	# generic app or command line tool
	BINARY=$(EXEC)/$(EXECUTABLE_NAME)
else	# release specific
	BINARY=$(EXEC)/$(EXECUTABLE_NAME)-$(DEBIAN_RELEASE)
endif	# ($(findstring -apple,$(TRIPLE)),-apple)

ifeq ($(WRAPPER_EXTENSION),app)
#	STDCFLAGS := -DFAKE_MAIN $(STDCFLAGS)	# application
else # not an app
ifeq ($(findstring -apple,$(TRIPLE)),-apple)
	LDFLAGS := -dynamiclib -install_name @rpath/$(NAME_EXT)/Versions/Current/MacOS/$(PRODUCT_NAME) -undefined dynamic_lookup $(LDFLAGS)
else
	LDFLAGS := -shared -Wl,-soname,$(NAME_EXT) $(LDFLAGS)	# any other bundle
endif	# LDFLAGS
endif	# not an app
endif	# ($(BINARY),)	# not yet defined

	# still not defined - use default
	BINARY?=$(EXEC)/$(EXECUTABLE_NAME)

# expand patterns in SOURCES (feature is not used by QuantumCode)
XSOURCES := $(wildcard $(SOURCES))

# get the objects from all sources we need to compile and link
OBJCSRCS   := $(filter %.m %.mm,$(XSOURCES))
CSRCS   := $(filter %.c %.cpp %.c++,$(XSOURCES))
LEXSRCS := $(filter %.l %.lm,$(XSOURCES))
YACCSRCS := $(filter %.y %.ym,$(XSOURCES))
# FIXME: we have no rules yet how to process LEXSRCS and YACCSRCS

# sources that drive the compiler
# FIXME: include LEX/YACC?
SRCOBJECTS := $(OBJCSRCS) $(CSRCS)

OBJECTS := $(SRCOBJECTS:%.m=$(TTT)+%.o)
OBJECTS := $(OBJECTS:%.mm=$(TTT)+%.o)
OBJECTS := $(OBJECTS:%.c=$(TTT)+%.o)
OBJECTS := $(OBJECTS:%.cpp=$(TTT)+%.o)
OBJECTS := $(OBJECTS:%.c++=$(TTT)+%.o)

# PHP and shell scripts
PHPSRCS   := $(filter %.php,$(XSOURCES))
# could use OBJECTS and ifeq ($(TRIPLE),php)
PHPOBJECTS := $(PHPSRCS:%.php=$(TTT)+%.o)
SHSRCS   := $(filter %.sh,$(XSOURCES))

# Info.plist
INFOPLISTS   := $(filter Info.plist Info%.plist %Info.plist %Info%.plist,$(XSOURCES))

# Entitlements
ENTITLEMENTS   := $(filter %.entitlements,$(XSOURCES))
ifeq ($(strip $(ENTITLEMENTS)),)
	ENTITLEMENTS := /tmp/mySTEP-default.entitlements
endif

# Assets
ASSETS   := $(filter %.xcassets,$(XSOURCES))

# subprojects
SUBPROJECTS := $(filter %.qcodeproj,$(XSOURCES))

# header files
HEADERSRC := $(filter %.h %.pch,$(XSOURCES))

# additional debian control files
DEBIAN_CONTROL := $(filter %.preinst %.postinst %.prerm %.postrm %.conffiles,$(XSOURCES))

# all sources that are processed specially
PROCESSEDSRC := $(SRCOBJECTS) $(PHPSRCS) $(SHSRCS) $(INFOPLISTS) $(HEADERSRC) $(SUBPROJECTS) $(ENTITLEMENTS) $(ASSETS) $(DEBIAN_CONTROL)

# all remaining selected (re)sources
RESOURCES := $(filter-out $(PROCESSEDSRC),$(XSOURCES))

# translate $(HOSTTYPE)-$(OSTYPE) to Debian architecture names
ifeq ($(HOSTTYPE)-$(OSTYPE),arm-linux-gnueabi)
DEBIAN_INSTALL_ARCH := armel
else ifeq ($(HOSTTYPE)-$(OSTYPE),arm-linux-gnueabihf)
DEBIAN_INSTALL_ARCH := armhf
else ifeq ($(HOSTTYPE)-$(OSTYPE),aarch64-linux-gnu)
DEBIAN_INSTALL_ARCH := arm64
else ifeq ($(HOSTTYPE)-$(OSTYPE),i486-linux-gnu)
DEBIAN_INSTALL_ARCH := i386
else ifeq ($(HOSTTYPE)-$(OSTYPE),x86_64-linux-gnu)
DEBIAN_INSTALL_ARCH := amd64
else ifeq ($(HOSTTYPE)-$(OSTYPE),mips-linux-gnueabi)
DEBIAN_INSTALL_ARCH := mipsel
else ifeq ($(HOSTTYPE)-$(OSTYPE),riscv64-linux-gnu)
DEBIAN_INSTALL_ARCH := riscv64
else ifeq ($(HOSTTYPE)-$(OSTYPE),riscv64-linux-gnu)
DEBIAN_INSTALL_ARCH := riscv64
else ifeq ($(shell uname -s),Darwin)
DEBIAN_INSTALL_ARCH := $(shell echo $$HOSTTYPE | tr '_' '-')-apple
endif

ifeq ($(DEBIAN_ARCHITECTURES),)	# not yet defined - define some defaults

# ifeq ($(RUN),true)
# take only the arch of the "run device"? But there may be more than one
# endif

ifeq ($(strip $(SRCOBJECTS)),)	# empty SOURCES always results in a single space character
DEBIAN_ARCHITECTURES := all
else ifeq ($(shell uname -s),Darwin)	# we have a batch of native and cross-compilers
# FIXME: find out which ones are really available
DEBIAN_ARCHITECTURES := x86-64-apple arm64-apple armel armhf arm64 i386 mipsel riscv64
else ifneq ($(DPKG),)	# ask dpkg
DEBIAN_ARCHITECTURES := $(shell $(DPKG) --print-architecture) $(shell $(DPKG) --print-foreign-architectures)
ifeq ($(DEBIAN_ARCHITECTURES),)	# no response, use build host
DEBIAN_ARCHITECTURES := $(DEBIAN_INSTALL_ARCH)
endif
else # use build host default
DEBIAN_ARCHITECTURES := $(DEBIAN_INSTALL_ARCH)
endif

ifneq ($(strip $(PHPOBJECTS)),)	# empty PHPSOURCES always results in a single space character
DEBIAN_ARCHITECTURES := $(DEBIAN_ARCHITECTURES) php
endif
endif	# not yet defined - define some defaults

# recursively make for all architectures $(DEBIAN_ARCHITECTURES) and RELEASES as defined in DEBIAN_DEPENDS
ifeq ($(DEBIAN_RELEASES),)
DEBIAN_R=$(shell echo "$(DEBIAN_DEPENDS)" "$(DEBIAN_RECOMMENDS) $(DEBIAN_CONFLICTS) $(DEBIAN_REPLACES) $(DEBIAN_PROVIDES)" | tr ',' '\n' | fgrep ':' | sed 's/ *\(.[^:]\):.*/\1/g' | sort -u)
ifneq ($(DEBIAN_R),)
DEBIAN_RELEASES="+++ please define DEBIAN_RELEASES instead of using suite:package in DEPENDS, RECOMMENDS, CONFLICTS etc. +++"
endif
endif
ifeq ($(DEBIAN_RELEASES),)
DEBIAN_RELEASES := "staging"
endif

# this is the default/main target on the outer level

ifeq ($(NOCOMPILE),true)
build:	build_subprojects build_sh build_doxy build_architectures install_local
	# done build nocompile
else
build:	build_subprojects build_sh build_doxy build_architectures deploy_remote launch_remote
endif
	# done build
	@echo build done for: $(DEBIAN_ARCHITECTURES)
	@date

clean:
ifeq ($(RECURSIVE),true)
# SUBPROJECTS: $(SUBPROJECTS)
# RECURSIVE: $(RECURSIVE)
ifneq "$(strip $(SUBPROJECTS))" ""
	@for SUBPROJECT in $(SUBPROJECTS); \
	do \
		( \
		unset TRIPLE PRODUCT_NAME DEBIAN_ARCHITECTURES DEBIAN_DEPENDS DEBIAN_RECOMMENDS DEBIAN_DESCRIPTION DEBIAN_PACKAGE_NAME \
			FRAMEWORKS FMWKS INCLUDES LIBS INSTALL_PATH PRODUCT_NAME SOURCES WRAPPER_EXTENSION FRAMEWORK_VERSION; \
		export RECURSIVE; \
		cd $$(dirname $$SUBPROJECT) && echo Entering directory $$(pwd) for $$SUBPROJECT && ACTION=clean ./$$(basename $$SUBPROJECT) || break ; \
		echo Leaving directory $$(pwd); \
		); \
	done
endif
endif
	@[ -d build ] && chmod -Rf u+w build || true	# rm -rf refuses to delete files without write mode
	@rm -rf build
	@echo CLEAN done.

debug:	# see http://www.oreilly.com/openbook/make3/book/ch12.pdf
	$(for v,$(V), \
	$(warning $v = $($v)))

###
### copy/install $DATA and $FILES and $DEBIAN_RAW_FILES $DEBIAN_RAW_PATH $DEBIAN_RAW_SUBDIR
### build_deb (only)
### architecture all-packages are part of machine specific Packages.gz (!)
### there is not necessarily a special binary-all directory but we can do that

### FIXME: directly use the DEBIAN_ARCH names for everything

build_architectures:
	# build_architectures
	@echo build_architectures
	@echo PATH: $(PATH)
	# DEBIAN_RELEASE: $(DEBIAN_RELEASE)
	# DEBIAN_SECTION: $(DEBIAN_SECTION)
	# DEBIAN_AREA: $(DEBIAN_AREA)
	# DEBIAN_PACKAGE_VERSION: $(DEBIAN_PACKAGE_VERSION)
	# DEBIAN_PACKAGE_NAME: $(DEBIAN_PACKAGE_NAME)
	# DEBIAN_ARCH: $(DEBIAN_ARCH)
	# TRIPLE: $(TRIPLE)
ifneq ($(DEBIAN_ARCHITECTURES),none)
ifneq ($(DEBIAN_ARCHITECTURES),)
# ifeq ($(RUN),true)
# take only the release of the RUN device?
# note: these shell commands do NOT automatically inherit the variables defined in this Makefile!
	@echo DEBIAN_RELEASES: $(DEBIAN_RELEASES); \
	unset IPHONEOS_DEPLOYMENT_TARGET WATCHOS_DEPLOYMENT_TARGET TVOS_DEPLOYMENT_TARGET XROS_DEPLOYMENT_TARGET DRIVERKIT_DEPLOYMENT_TARGET; \
	for PHASE in make_binary build_deb; do \
	echo "  PHASE $$PHASE"; \
	for DEBIAN_RELEASE in $(DEBIAN_RELEASES); do \
		echo "  REL  $$DEBIAN_RELEASE"; \
		export DEBIAN_PACKAGE_VERSION="$(DEBIAN_PACKAGE_VERSION)"; \
		case "$$DEBIAN_RELEASE" in \
			any | staging ) : generic;; \
			etch | lenny | squeeze | wheezy | jessie | stretch | buster | bookworm | bullseye | trixie | forky | duke ) : Debian;; \
			darwin* ) : Darwin;; \
			* ) echo "!!! invalid release $$DEBIAN_RELEASE - aborted !!!"; exit 1;; \
		esac; \
		export DEBIAN_RELEASE="$$DEBIAN_RELEASE"; \
		for DEBIAN_ARCH in $(DEBIAN_ARCHITECTURES); do \
			EXIT=1; \
			echo "  CHCK $$DEBIAN_RELEASE/$$DEBIAN_ARCH/$$PHASE"; \
			case "$$DEBIAN_RELEASE/$$DEBIAN_ARCH/$$PHASE" in \
				 */arm64-apple/make_binary ) continue;; \
				 any/*-apple/* | staging/*-apple/* | darwin*/*-apple/* ) : ok;; \
				 darwin*/*/* ) continue;; \
				 etch/arm64/* | lenny/arm64/* | squeeze/arm64/* | wheezy/arm64/* ) continue;; \
				 etch/riscv64/* | lenny/riscv64/* | squeeze/riscv64/* | wheezy/riscv64/* | jessie/riscv64/* | stretch/riscv64/* ) continue;; \
				 forky/mipsel/* ) continue;; \
				 */*-apple/* ) continue;; \
				 */php/build_deb ) continue;; \
			esac; \
			echo "  ARCH $$DEBIAN_ARCH ($$DEBIAN_RELEASE) "; \
			case "$$DEBIAN_ARCH" in \
			armel ) export TRIPLE=arm-linux-gnueabi;; \
			armhf ) export TRIPLE=arm-linux-gnueabihf;; \
			arm64 ) export TRIPLE=aarch64-linux-gnu;; \
			i386 ) export TRIPLE=i486-linux-gnu;; \
			amd64 ) export TRIPLE=x86_64-linux-gnu;; \
			mipsel ) export TRIPLE=mipsel-linux-gnu;; \
			riscv64 ) export TRIPLE=riscv64-linux-gnu;; \
			x86-64-apple | arm64-apple ) export TRIPLE=$$DEBIAN_ARCH;; \
			php ) export TRIPLE=php;; \
			*-*-* ) export TRIPLE="$$DEBIAN_ARCH";; \
			* ) export TRIPLE=unknown-linux-gnu;; \
			esac; \
			export DEBIAN_ARCH="$$DEBIAN_ARCH"; \
			export TRIPLE="$$TRIPLE"; \
			echo "  BLD  $$PHASE for $$DEBIAN_RELEASE / $(DEBIAN_PACKAGE_VERSION) / $$DEBIAN_ARCH using $$TRIPLE ***"; \
			export | fgrep DEBIAN; \
			$(QUIET)make $(JOBS) -f $(QuantumSTEP)/System/Sources/Frameworks/mySTEP.make $$PHASE; \
			echo "  DONE $$PHASE for $$DEBIAN_RELEASE / $$DEBIAN_PACKAGE_VERSION / $$DEBIAN_ARCH using $$TRIPLE ***"; \
		done ;\
	echo "$$DEBIAN_RELEASE" done; \
	done; \
	done; \
	$(QUIET)make -f $(QuantumSTEP)/System/Sources/Frameworks/mySTEP.make install_local;
endif
endif
	@echo build_architectures done for $(DEBIAN_ARCHITECTURES)

__dummy__:
	# dummy target to allow for comments while setting more make variables
	
# override if (stripped) package is built using xcodebuild
RUN_CMD ?= run

# add default frameworks (unless we build the default frameworks and they are not specified)
ifneq ($(PRODUCT_NAME).$(WRAPPER_EXTENSION),Foundation.framework)
ifneq ($(PRODUCT_NAME).$(WRAPPER_EXTENSION),AppKit.framework)
ifneq ($(PRODUCT_NAME).$(WRAPPER_EXTENSION),CoreData.framework)
ifneq ($(PRODUCT_NAME).$(WRAPPER_EXTENSION),Cocoa.framework)
ifeq ($(filter Cocoa,$(FRAMEWORKS)),)
FRAMEWORKS := Cocoa $(FRAMEWORKS)
endif
ifeq ($(filter CoreData,$(FRAMEWORKS)),)
FRAMEWORKS := CoreData $(FRAMEWORKS)
endif
ifeq ($(filter AppKit,$(FRAMEWORKS)),)
FRAMEWORKS := AppKit $(FRAMEWORKS)
endif
ifeq ($(filter Foundation,$(FRAMEWORKS)),)
FRAMEWORKS := Foundation $(FRAMEWORKS)
endif
endif
endif
endif
endif

ifneq ($(findstring -apple,$(TRIPLE)),-apple)
INCLUDES += -I$(TOOLCHAIN)/$(TRIPLE)/include/freetype2
endif

#ifeq ($(findstring -apple,$(TRIPLE)),-apple)
#LNK :=
#else
LNK := .link
#endif

# allow to use #import <framework/header.h> while building the framework
ifeq ($(WRAPPER_EXTENSION),framework)
INCLUDES := -I$(PKG)/$(NAME_EXT)/$(CONTENTS)/Headers$(LNK) $(INCLUDES)
endif
INCLUDES := -I$(TTT) $(INCLUDES)

ifneq ($(strip $(OBJCSRCS)),)	# any objective C source
ifeq ($(findstring -apple,$(TRIPLE)),-apple)
# check if each framework exists in /System/Library/*Frameworks or explicitly include/link from $(QuantumSTEP)
### FIXME: why do we need this? Darwin only...
### Darwin should use -F and the framework path!
### FIXME: list of locations should be a default list which can be extended by project settings!
FMWK_PATHS := /System/Library/Frameworks $(QuantumSTEP)/Library/Frameworks $(QuantumSTEP)/System/Library/Frameworks $(QuantumSTEP)/System/Library/PrivateFrameworks $(QuantumSTEP)/Developer/Library/Frameworks

### FIXME: generate automatically from FMWK_PATHS
INCLUDES := $(INCLUDES) $(shell for FMWK in CoreFoundation $(FRAMEWORKS); \
	do \
	if [ -d "/System/Library/Frameworks/$${FMWK}.framework" ]; \
	then :; \
	elif [ -d "$(QuantumSTEP)/Library/Frameworks/$$FMWK.framework" ]; \
	then echo "-I$(QuantumSTEP)/Library/Frameworks/$$FMWK.framework/Versions/Current/Headers$(LNK)"; \
	elif [ -d "$(QuantumSTEP)/System/Library/Frameworks/$$FMWK.framework" ]; \
	then echo "-I$(QuantumSTEP)/System/Library/Frameworks/$$FMWK.framework/Versions/Current/Headers$(LNK)"; \
	elif [ -d "$(QuantumSTEP)/System/Library/PrivateFrameworks/$$FMWK.framework" ]; \
	then echo "-I$(QuantumSTEP)/System/Library/PrivateFrameworks/$$FMWK.framework/Versions/Current/Headers$(LNK)"; \
	elif [ -d "$(QuantumSTEP)/Developer/Library/Frameworks/$$FMWK.framework" ]; \
	then echo "-I$(QuantumSTEP)/Developer/Library/Frameworks/$$FMWK.framework/Versions/Current/Headers$(LNK)"; \
	else echo "-I$$FMWK.headers$(LNK)"; \
	fi; done)

### FIXME: why do we need this? Darwin only...
LIBS := $(LIBS) $(shell for FMWK in CoreFoundation $(FRAMEWORKS); \
	do \
	if [ -d "/System/Library/Frameworks/$${FMWK}.framework" ]; \
	then echo -framework "$$FMWK"; \
	elif [ -d "$(QuantumSTEP)/Library/Frameworks/$$FMWK.framework" ]; \
	then echo "$(QuantumSTEP)/Library/Frameworks/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK.dylib"; \
	elif [ -d "$(QuantumSTEP)/System/Library/Frameworks/$$FMWK.framework" ]; \
	then echo "$(QuantumSTEP)/System/Library/Frameworks/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK.dylib"; \
	elif [ -d "$(QuantumSTEP)/System/Library/PrivateFrameworks/$$FMWK.framework" ]; \
	then echo "$(QuantumSTEP)/System/Library/PrivateFrameworks/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK.dylib"; \
	elif [ -d "$(QuantumSTEP)/Developer/Library/Frameworks/$$FMWK.framework" ]; \
	then echo "$(QuantumSTEP)/Developer/Library/Frameworks/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK.dylib"; \
	else echo "lib$$FMWK.dylib"; \
	fi; done)
else
# look up headers and libs to link
INCLUDES := $(INCLUDES) $(shell for FMWK in $(FRAMEWORKS); \
	do \
	if [ -d "$(QuantumSTEP)/Library/Frameworks/$$FMWK.framework" ]; \
	then echo "-I$(QuantumSTEP)/Library/Frameworks/$$FMWK.framework/Versions/Current/Headers$(LNK)"; \
	elif [ -d "$(QuantumSTEP)/System/Library/Frameworks/$$FMWK.framework" ]; \
	then echo "-I$(QuantumSTEP)/System/Library/Frameworks/$$FMWK.framework/Versions/Current/Headers$(LNK)"; \
	elif [ -d "$(QuantumSTEP)/System/Library/PrivateFrameworks/$$FMWK.framework" ]; \
	then echo "-I$(QuantumSTEP)/System/Library/PrivateFrameworks/$$FMWK.framework/Versions/Current/Headers$(LNK)"; \
	elif [ -d "$(QuantumSTEP)/Developer/Library/Frameworks/$$FMWK.framework" ]; \
	then echo "-I$(QuantumSTEP)/Developer/Library/Frameworks/$$FMWK.framework/Versions/Current/Headers$(LNK)"; \
	else echo "-I$$FMWK$(LNK)"; \
	fi; done)

### hier fehlt vermutlich noch der -rpath-link!

FMWKS := $(FMWKS) $(shell for FMWK in $(FRAMEWORKS); \
	do \
	for DIR in $(QuantumSTEP)/Library/Frameworks $(QuantumSTEP)/System/Library/Frameworks $(QuantumSTEP)/System/Library/PrivateFrameworks $(QuantumSTEP)/Developer/Library/Frameworks; \
		do \
		if [ -r $$DIR/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK-$(DEBIAN_RELEASE).so ]; \
		then echo $$DIR/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK-$(DEBIAN_RELEASE).so; \
		elif [ -r $$DIR/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK-$(DEBIAN_RELEASE_FALLBACK).so ]; \
		then echo $$DIR/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK-$(DEBIAN_RELEASE_FALLBACK).so; \
		elif [ -r $$DIR/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK.so ]; \
		then echo $$DIR/$$FMWK.framework/Versions/Current/$(T)/lib$$FMWK.so; \
		elif [ -L $$DIR/$$FMWK.framework/Versions/Current/$(T)/$$FMWK ]; \
		then echo $$DIR/$$FMWK.framework/Versions/Current/$(T)/$$FMWK; \
		fi; \
		done; \
	done)

# FMWKS := $(addprefix -l ,$(FRAMEWORKS))
endif
endif

ifeq ($(findstring -apple,$(TRIPLE)),-apple)
LIBRARIES := \
		$(FMWKS) \
		$(LIBS)
else ifeq ($(TRIPLE),php)
# nothing
else
LIBRARIES := \
		-Wl,-rpath-link,$(QuantumSTEP)/usr/lib \
		-Wl,-rpath-link,$(TOOLCHAIN)/lib \
		-L$(QuantumSTEP)/usr/lib \
		-L$(TOOLCHAIN)/lib

LIBRARIES += $(FMWKS) $(LIBS)

# FIXME: do we still need this?
ifneq ($(OBJCSRCS)$(FMWKS),)
LIBRARIES += -lgcc_s
endif

endif

ifneq ($(OBJCSRCS)$(FMWKS),)
ifeq ($(filter -lobjc,$(LIBRARIES)),)
LIBRARIES += -lobjc
endif
ifeq ($(filter -lm,$(LIBRARIES)),)
LIBRARIES += -lm
endif
endif

# setup gcc

.SUFFIXES : .o .c .cpp .m .mm .lm .ym

ifeq ($(BUILD_FOR_DEPLOYMENT),true)
# ifneq ($(BUILD_STYLE),Development)
# optimize for speed
OPTIMIZE := 2
# should also remove headers and symbols
#	STRIP_Framework := true
# remove Darwin code
#	STRIP_Darwin := true
# install in our file system so that we can build the package
INSTALL := true
# don't send to the device
DEPLOY := false
# and don't run
RUN := false
endif

OPTIMIZE := $(GCC_OPTIMIZATION_LEVEL)

# default to optimize depending on BUILD_STYLE
ifeq ($(OPTIMIZE),)
ifeq ($(BUILD_STYLE),Development)
OPTIMIZE := -O0
endif
ifeq ($(BUILD_STYLE),Deployment)
OPTIMIZE := -Os
endif
endif

# add architecture specific CFLAGS

# workaround for bug in arm-linux-gnueabi toolchain
ifeq ($(TRIPLE),arm-linux-gnueabi)
OPTIMIZE := 3
STDCFLAGS += -fno-section-anchors -ftree-vectorize -mfpu=neon -mfloat-abi=softfp
endif
ifeq ($(TRIPLE),arm-linux-gnueabihf)
OPTIMIZE := 3
# we could try -mfloat-abi=hardfp
# see https://wiki.linaro.org/Linaro-arm-hardfloat
STDCFLAGS += -fno-section-anchors -ftree-vectorize # -mfpu=neon -mfloat-abi=hardfp
endif

ifeq ($(findstring -apple,$(TRIPLE)),-apple)
STDCFLAGS += -Wno-deprecated-declarations
else
STDCFLAGS += -rdynamic
endif

STDCFLAGS += -fsigned-char

# set up appropriate STDCFLAGS for $(TRIPLE)

# -Wall
WARNINGS =  -Wno-shadow -Wpointer-arith -Wno-import

# define as Objective-C string so that NSBundle knows it for finding the correct subdirectory
DEFINES += -DARCHITECTURE=@\"$(TRIPLE)\"
DEFINES += -DHAVE_MMAP

# add -v to debug include search path issues
STDCFLAGS += -g -fPIC -O$(OPTIMIZE) $(WARNINGS) $(DEFINES) $(INCLUDES)

ifeq ($(PROFILING),YES)
STDCFLAGS := -pg $(STDCFLAGS)
endif

# ifeq ($(GCC_WARN_ABOUT_MISSING_PROTOTYPES),YES)
# STDCFLAGS :=  -Wxyz $(STDCFLAGS)
# endif

# should be solved differently
ifneq ($(TRIPLE),arm-zaurus-linux-gnu)
OBJCFLAGS := $(STDCFLAGS) -fconstant-string-class=NSConstantString -D_NSConstantStringClassName=NSConstantString
endif

# define rules for .SUFFIXES

# adding /+ to the file path looks strange but is to avoid problems with ../neighbour/source.m
# if someone knows how to easily substitute ../ by ++/ or .../ in TARGET_BUILD_DIR we could avoid some other minor problems
# FIXME: please use $(subst ...)

# FIXME: this does not recognize changes/dependencies on .h files of a framework

$(TTT)+%.o: %.m	# Obj-C
	@- mkdir -p $(TTT)+$(*D)
	# compile $< -> $*.o
	@echo "  OBJC $(TTT)+$*.o"
	@if ! $(CC) -v 2>/dev/null; then echo "can't find $(CC)"; false; fi
ifeq ($(INSPECT),true)
	$(QUIET)$(CC) -c -std=gnu99 $(OBJCFLAGS) -E $< -o $(TTT)+$*.i	# store preprocessor result for debugging
	$(QUIET)$(CC) -c -std=gnu99 $(OBJCFLAGS) -S $< -o $(TTT)+$*.S	# store assembler source for debugging
endif
	$(QUIET)$(CC) -c -std=gnu99 $(OBJCFLAGS) $< -o $(TTT)+$*.o

$(TTT)+%.o: %.mm	# Obj-C++
	@- mkdir -p $(TTT)+$(*D)
	@echo "  OB++ $(TTT)+$*.o"
	# compile $< -> $*.o
	@if ! $(CXX) -v 2>/dev/null; then echo "can't find $(CC)"; false; fi
ifeq ($(INSPECT),true)
	$(QUIET)$(CXX) -c $(OBJCXXFLAGS) $(OBJCFLAGS) -E $< -o $(TTT)+$*.i	# store preprocessor result for debugging
	$(QUIET)$(CXX) -c $(OBJCXXFLAGS) $(OBJCFLAGS) -S $< -o $(TTT)+$*.S	# store assembler source for debugging
endif
	$(QUIET)$(CXX) -c $(OBJCXXFLAGS) $(OBJCFLAGS) $< -o $(TTT)+$*.o

$(TTT)+%.o: %.c	# C
	@- mkdir -p $(TTT)+$(*D)
	@echo "  CC   $(TTT)+$*.o"
	# compile $< -> $*.o
	@if ! $(CC) -v 2>/dev/null; then echo "can't find $(CC)"; false; fi
	$(QUIET)$(CC) -c -std=gnu99 $(STDCFLAGS) $< -o $(TTT)+$*.o

$(TTT)+%.o: %.cpp	# C++
	@- mkdir -p $(TTT)+$(*D)
	@echo "  C++  $(TTT)+$*.o"
	# compile $< -> $*.o
	@if ! $(CC) -v 2>/dev/null; then echo "can't find $(CC)"; false; fi
	$(QUIET)$(CC) -c $(STDCFLAGS) $< -o $(TTT)+$*.o

$(TTT)+%.o: %.php
	@echo "  PHP  $(TTT)+$*.o"
	# make $(TTT)+$*.o from $<
	@- mkdir -p $(TTT)+$(*D)
ifneq ($(PHP),)
	$(PHP) -l $< && $(PHP) -w $< >$(TTT)+$*.o
endif

# FIXME: handle .lm .ym
# FIXME: handle .xib
# FIXME: handle.xcassets

#
# makefile targets
#

# FIXME: we can't easily specify the build order (e.g. Foundation first, then AppKit and finally Cocoa)

build_subprojects:
	# build_subprojects
	# DEBIAN_RELEASE: $(DEBIAN_RELEASE)
	# DEBIAN_ARCHITECTURES: $(DEBIAN_ARCHITECTURES)
	# SRCOBJECTS: $(SRCOBJECTS)
	# PROJECT_NAME: $(PROJECT_NAME)
	# PRODUCT_NAME: $(PRODUCT_NAME)
	# FRAMEWORK_VERSION: $(FRAMEWORK_VERSION)
	# WRAPPER_EXTENSION: $(WRAPPER_EXTENSION)
ifeq ($(RECURSIVE),true)
	# SUBPROJECTS: $(SUBPROJECTS)
	# RECURSIVE: $(RECURSIVE)
ifneq "$(strip $(SUBPROJECTS))" ""
	@for i in $(SUBPROJECTS); \
	do \
		( \
		echo "  SUB  $$i"; \
		unset TRIPLE PRODUCT_NAME DEBIAN_ARCHITECTURES DEBIAN_DEPENDS DEBIAN_RECOMMENDS DEBIAN_DESCRIPTION DEBIAN_PACKAGE_NAME \
			FRAMEWORKS FMWKS INCLUDES LIBS INSTALL_PATH PRODUCT_NAME SOURCES WRAPPER_EXTENSION FRAMEWORK_VERSION; \
		cd $$(dirname $$i) && \
			echo Entering directory $$(pwd) && \
			./$$(basename $$i) $(SUBCMD) || \
				break ; \
			echo Leaving directory $$(pwd) \
		); \
	done
endif
endif

make_bundle:
	# make bundle
	# DEBIAN_RELEASE: $(DEBIAN_RELEASE)
	# DEBIAN_PACKAGE_VERSION: $(DEBIAN_PACKAGE_VERSION)
	# DEBIAN_PACKAGE_NAME: $(DEBIAN_PACKAGE_NAME)
	# DEBIAN_ARCH: $(DEBIAN_ARCH)
	# TRIPLE: $(TRIPLE)
	# T: $(T)
	# TTT: $(TTT)
	# EXEC: $(EXEC)
	# BINARY: $(BINARY)
	# PKG/NAME_EXT/CONTENTS: $(PKG)/$(NAME_EXT)/$(CONTENTS)

make_exec: "$(EXEC)"
	# make exec "$(EXEC)"

make_binary: make_exec "$(BINARY)"
	# make binary "$(EXEC)"
	$(QUIET) [ -f "$(BINARY)" ] && ls -l "$(BINARY)" || true
ifeq ($(findstring -apple,$(TRIPLE)),-apple)
ifeq ($(WRAPPER_EXTENSION),app)
	# create "$(ENTITLEMENTS)"
	expr "$(ENTITLEMENTS)" : "/tmp/*" >/dev/null && echo >$(ENTITLEMENTS) '<?xml version="1.0" encoding="UTF-8"?> \
	<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"> \
	<plist version="1.0"> \
	<dict> \
	    <key>com.apple.security.app-sandbox</key> \
	    <false/> \
	    <key>com.apple.security.files.user-selected.read-write</key> \
	    <false/> \
	</dict> \
	</plist>' || true
	[ -x /usr/bin/codesign ] && echo "  SIGN" && /usr/bin/codesign --force --sign - --entitlements $(ENTITLEMENTS) --timestamp=none --generate-entitlement-der "$(PKG)/$(NAME_EXT)"
endif
endif
	# make binary "$(EXEC)" done

build_sh: bundle
	# SHSRCS: $(SHSRCS)
	$(QUIET)for SH in $(SHSRCS); do \
		echo "  SH   $$SH"; \
		mkdir -p "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/" && \
		chmod -Rf u+w "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/" && \
		cp -pf "$$SH" "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/" && \
		chmod -R go-w "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/"; \
	done
	@echo build_sh finished

DOXYDIST = "$(QuantumSTEP)/System/Installation/Doxy"

build_doxy:	build/$(PRODUCT_NAME).docset
	# build_doxy
	# BUILD_DOCUMENTATION: $(BUILD_DOCUMENTATION)
ifeq ($(BUILD_DOCUMENTATION),true)
	@echo "  DOXY  "
	$(QUIET)- rsync -vaz ~/bk ~/test
	$(QUIET)- true && [ -r build/$(PRODUCT_NAME).docset/html/index.html ] && rsync -avz $(PRODUCT_NAME).docset $(DOXYDIST)/ && \
		( echo "<h1>Quantumstep Framework Documentation</h1>"; \
		  echo "<ul>"; \
	      for f in *.docset; \
	      do BN=$$(basename $$f .docset); \
		    echo "<li><a href=\"$$BN.docset/html/classes.html\">$$BN.framework</a></li>"; \
	      done; \
	      echo "<ul>" \
	    ) >index.html )

	$(QUIET)- false && [ -r build/$(PRODUCT_NAME).docset/html/index.html ] && (cd build && $(TAR) cf - $(PRODUCT_NAME).docset) | \
		(mkdir -p $(DOXYDIST) && cd $(DOXYDIST) && rm -rf $(DOXYDIST)/$(PRODUCT_NAME).docset && \
		$(TAR) xf - && \
		( echo "<h1>Quantumstep Framework Documentation</h1>"; \
		  echo "<ul>"; \
		  for f in *.docset; \
		  do BN=$$(basename $$f .docset); \
			echo "<li><a href=\"$$BN.docset/html/classes.html\">$$BN.framework</a></li>"; \
		  done; \
		  echo "<ul>" \
		) >index.html )
endif

# rebuild if any header was changed

build/$(PRODUCT_NAME).docset:	$(HEADERSRC)
ifeq ($(WRAPPER_EXTENSION),framework)
ifeq ($(BUILD_DOCUMENTATION),true)
	@echo "  DOXY  "
	$(QUIET)mkdir -p build
	$(QUIET)- $(DOXYGEN) -g build/$(PRODUCT_NAME).doxygen
	$(QUIET)pwd
	echo "PROJECT_NAME      = \"$(PRODUCT_NAME).$(WRAPPER_EXTENSION)\"" >>build/$(PRODUCT_NAME).doxygen
	echo "PROJECT_BRIEF      = \"a QuantumSTEP framework\"" >>build/$(PRODUCT_NAME).doxygen
#	echo "INPUT = $(SOURCES)" >>build/$(PRODUCT_NAME).doxygen
	echo "INPUT = $^" >>build/$(PRODUCT_NAME).doxygen
#	echo "INPUT = $$PWD" >>build/$(PRODUCT_NAME).doxygen
	echo "OUTPUT_DIRECTORY = $@" >>build/$(PRODUCT_NAME).doxygen
	echo "GENERATE_LATEX   = NO" >>build/$(PRODUCT_NAME).doxygen
	echo "UML_LOOK         = YES" >>build/$(PRODUCT_NAME).doxygen
	echo "RECURSIVE        = YES" >>build/$(PRODUCT_NAME).doxygen
	echo "SOURCE_BROWSER   = NO" >>build/$(PRODUCT_NAME).doxygen
	echo "VERBATIM_HEADERS = YES" >>build/$(PRODUCT_NAME).doxygen
	echo "EXCLUDE_PATTERNS = */build */.svn *.php" >>build/$(PRODUCT_NAME).doxygen
	echo "GENERATE_DOCSET  = YES" >>build/$(PRODUCT_NAME).doxygen
	echo "DOCSET_BUNDLE_ID = com.quantumstep.$(PRODUCT_NAME)" >>build/$(PRODUCT_NAME).doxygen
	$(QUIET)- $(DOXYGEN) build/$(PRODUCT_NAME).doxygen && touch $@
#	make -C build/DoxygenDocs.docset/html # install
endif
endif

#
# Debian package builder
# see http://www.debian.org/doc/debian-policy/ch-controlfields.html
#

# add default dependency

# FIXME: eigentlich sollte zu jedem mit mystep-/quantumstep- beginnenden Eintrag von "DEPENDS" ein >= $(VERSION) zugefuegt werden
# damit auch abhaengige Pakete einen Versions-Upgrade bekommen

# FIXME: allow to disable -dev and -dbg if we are marked "private"
# allow to disable building debian packages

build_deb: build_debian_packages
	@echo build_deb done

DEBIAN_ARCH:=$(subst _,-,$(DEBIAN_ARCH))

ifeq ($(DEBIAN_NOPACKAGE),)
ifneq ($(DEBIAN_ARCH),none)
ifneq ($(DEBIAN_ARCH),php)
# sequence is important because packages get stripped down in each stage
build_debian_packages: prepare_temp_files \
	"$(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)-dbg_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb" \
	"$(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)-dev_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb" \
	"$(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb"
else	# $(DEBIAN_ARCH),php
build_debian_packages: prepare_temp_files \
	"$(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb"
endif	# $(DEBIAN_ARCH),php
	# debian_packages
	# DEBIAN_ARCH=$(DEBIAN_ARCH)
	# TRIPLE=$(TRIPLE)
	@echo build_debian_packages done
else
build_debian_packages:
	@echo no architecture for debian packages
endif	# $(DEBIAN_ARCH),none
else	# DEBIAN_NOPACKAGE
build_debian_packages:
	@echo packing_debian_packages skipped
endif

UNIQUE := $(shell mktemp -d -u mySTEP.XXXXXX)
TMP_DATA := $(UNIQUE)/data
TMP_CONTROL := $(UNIQUE)/control
TMP_DEBIAN_BINARY := $(UNIQUE)/debian-binary

prepare_temp_files:
	# prepare temp files in $(TMP_DATA) and $(TMP_CONTROL) using triple $(TRIPLE) and arch $(DEBIAN_ARCH)
	chmod -Rf u+w "/tmp/$(TMP_CONTROL)" "/tmp/$(TMP_DATA)" 2>/dev/null || true
	rm -rf "/tmp/$(TMP_CONTROL)" "/tmp/$(TMP_DATA)"
	mkdir -p "/tmp/$(TMP_CONTROL)" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)"
#	if [ -d "$(PKG)" ] ; then $(TAR) cf - --exclude .DS_Store --exclude .svn -C "$(PKG)" $(NAME_EXT) | (mkdir -p "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)" && cd "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)" && $(TAR) xvf -) ; fi
	if [ -d "$(PKG)" ] ; then rsync -avz --exclude .DS_Store --exclude .svn "$(PKG)/$(NAME_EXT)" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)"; fi
ifneq ($(FILES),)
	# additional files relative to install location
	echo FILES is obsolete
	exit 1
	$(TAR) cf - --exclude .DS_Store --exclude .svn -C "$(PWD)" $(FILES) | (mkdir -p "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)" && cd "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)" && $(TAR) xvf -)
endif
ifneq ($(DATA),)
	# additional files relative to root $(DATA)
	echo DATA is obsolete
	exit 1
	$(TAR) cf - --exclude .DS_Store --exclude .svn -C "$(PWD)" $(DATA) | (cd "/tmp/$(TMP_DATA)/" && $(TAR) xvf -)
endif
ifneq ($(DEBIAN_RAW_FILES),)
	mkdir -p "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(DEBIAN_RAW_PREFIX)"
ifeq ($(findstring //,/$(DEBIAN_RAW_SUBDIR)),//)
	# additional raw files relative to root: $(DEBIAN_RAW_SUBDIR)/$(DEBIAN_RAW_FILES) -> /tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(DEBIAN_RAW_PREFIX)
	$(TAR) cf - --exclude .DS_Store --exclude .svn -C $(DEBIAN_RAW_SUBDIR) $(DEBIAN_RAW_FILES) | (cd "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(DEBIAN_RAW_PREFIX)" && $(TAR) xvf -)
#	rsync -avz --exclude .DS_Store --exclude .svn $(DEBIAN_RAW_SUBDIR) $(DEBIAN_RAW_FILES) "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(DEBIAN_RAW_PREFIX)"
else
	# additional raw files relative to root: $(PWD)/$(DEBIAN_RAW_SUBDIR)/$(DEBIAN_RAW_FILES) -> /tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(DEBIAN_RAW_PREFIX)
	$(TAR) cf - --exclude .DS_Store --exclude .svn -C $(PWD)/$(DEBIAN_RAW_SUBDIR) $(DEBIAN_RAW_FILES) | (cd "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(DEBIAN_RAW_PREFIX)" && $(TAR) xvf -)
#	rsync -avz --exclude .DS_Store --exclude .svn $(PWD)/$(DEBIAN_RAW_SUBDIR) $(DEBIAN_RAW_FILES) "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(DEBIAN_RAW_PREFIX)")
endif
endif
	# unprotect
	chmod -Rf u+w "/tmp/$(TMP_DATA)" || true

prune_temp_files:	# never called!!! Intended to generalize the package builder variants
	# TRIPLE: $(TRIPLE)
	# WRAPPER_EXTENSION: $(WRAPPER_EXTENSION)
ifneq ($(TRIPLE),)
	# remove foreign architectures in /tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/ except $(TRIPLE)
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -name '*-linux-gnu*' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -path '*/MacOS' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -path '*/php' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
ifeq ($(WRAPPER_EXTENSION),framework)
ifneq ($(findstring -apple,$(TRIPLE)),-apple)
	# process multirelease framework (only for Debian)
	[ -f "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(PRODUCT_NAME)" ] || \
		ln -sf "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(PRODUCT_NAME)" || \
		: ln -sf "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/lib$(PRODUCT_NAME).so"
	ls -l /tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(PRODUCT_NAME)*
	( cd "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/" && \
	for NAME in "lib$(PRODUCT_NAME)-"*.so; \
	do [ "$$NAME" != "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" ] && rm -f "$$NAME"; \
	done; true )
endif # ($(findstring -apple,$(TRIPLE)),-apple)
endif # ($(WRAPPER_EXTENSION),framework)
else
	# remove foreign architectures for tools
	# TRIPLE: $(TRIPLE)
	# DATA: /tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/
	if [ -d "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/" ]; then \
		find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/" -maxdepth 1 "(" -name '*-linux-gnu*' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"; \
		find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/" -maxdepth 1 "(" -name 'MacOS' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"; \
	fi
endif # ($(TRIPLE),)
ifeq ($(WRAPPER_EXTENSION),framework)
ifneq ($(findstring -apple,$(TRIPLE)),-apple)
	rm -rf "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(PRODUCT_NAME)"
	rm -rf "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(PRODUCT_NAME)"
endif
endif

# filter "release:package" and "package [architecture..]"
# rules
#   ignore if it has any release: prefix and none does match $(DEBIAN_RELEASE)
#   ignore if it has [] and non architecture... does match $(DEBIAN_ARCH)

F = filter_dependencies() \
{ \
	tr ',' '\n' | \
	( \
	SEP="$$1"; \
	while read LINE; \
	do \
		if echo "$$LINE" | grep -q : && ! echo "$$LINE" | egrep -q "^$(DEBIAN_RELEASE):"; then continue; fi; \
		if echo "$$LINE" | grep -q '\[.*\]' && ! echo "$$LINE" | grep -q "\[[^]]*$(DEBIAN_ARCH).*\]"; then continue; fi; \
		LINE=$$(echo "$$LINE" | sed 's|.*:||' | sed 's|[ ]*\[.*\][ ]*||'); \
		if [ "$(TRIPLE)" = "php" ] && ! echo "$$LINE" | egrep -q '^quantumstep-|^letux-'; then continue; fi; \
		if [ "$$LINE" ]; then \
			printf "%s" "$$SEP $$LINE"; SEP=","; \
		fi; \
	done; \
	[ "$$SEP" = "," ] && echo ); \
}

"$(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb":
	# make debian package $(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb
	# DEBIAN_SECTION: $(DEBIAN_SECTION)
	# DEBIAN_PRIORITY: $(DEBIAN_PRIORITY)
	# DEBIAN_CONTROL: $(DEBIAN_CONTROL)
	# DEBIAN_DEPENDS: $(DEBIAN_DEPENDS)
	# DEBIAN_RECOMMENDS: $(DEBIAN_RECOMMENDS)
	# DEBIAN_CONFLICTS: $(DEBIAN_CONFLICTS)
	# DEBIAN_REPLACES: $(DEBIAN_REPLACES)
	# DEBIAN_PROVIDES: $(DEBIAN_PROVIDES)
	@echo "  DEB  $(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb"
	$(QUIET)mkdir -p "$(DEBDIST)/binary-$(DEBIAN_ARCH)" "$(DEBDIST)/archive"
	$(QUIET)chmod -Rf u+w "/tmp/$(TMP_CONTROL)" "/tmp/$(TMP_DATA)" 2>/dev/null || true
ifneq ($(TRIPLE),)
ifneq ($(WRAPPER_EXTENSION),)
	# remove foreign architectures in /tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/ except $(TRIPLE)
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -name '*-linux-gnu*' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -path '*/MacOS' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
	# find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -path '*/php' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
else
	# remove foreign architectures for tools
	# TRIPLE: $(TRIPLE)
	# DATA: /tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/bin/
	if [ -d "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/" ]; then \
		find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/" -maxdepth 1 "(" -name '*-linux-gnu*' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"; \
		find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/" -maxdepth 1 "(" -name 'MacOS' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"; \
	fi
endif
ifeq ($(WRAPPER_EXTENSION),framework)
	# remove headers
	rm -rf "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/Headers" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/Headers" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/Headers$(LNK)"
ifneq ($(findstring -apple,$(TRIPLE)),-apple)
	# process multirelease framework (only for Debian)
	[ -f "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(PRODUCT_NAME)" ] || \
		ln -sf "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(PRODUCT_NAME)" || \
		: ln -sf "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/lib$(PRODUCT_NAME).so"
	( cd "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/" && \
	for NAME in "lib$(PRODUCT_NAME)-"*.so; \
	do [ "$$NAME" != "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" ] && rm -f "$$NAME"; \
	done; true )
endif # ($(findstring -apple,$(TRIPLE)),-apple)
else # non-framework bundles and tools
ifneq ($(findstring -linux-,$(TRIPLE)),)
ifneq ($(filter-out staging none,$(DEBIAN_RELEASE)),)
	# provide the stable executable name in the release-specific package
	if [ -f "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(T)/$(EXECUTABLE_NAME)-$(DEBIAN_RELEASE)" ]; then \
		ln -sf "$(EXECUTABLE_NAME)-$(DEBIAN_RELEASE)" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(T)/$(EXECUTABLE_NAME)"; \
	fi
endif
endif
endif # ($(WRAPPER_EXTENSION),framework)
endif # ($(TRIPLE),)
ifeq ($(WRAPPER_EXTENSION),framework)
ifneq ($(findstring -apple,$(TRIPLE)),-apple)
	rm -rf "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(PRODUCT_NAME)"
	rm -rf "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(PRODUCT_NAME)"
endif
endif
	# create Receipts file
	$(QUIET)rm -rf "/tmp/$(TMP_DATA)/$(EMBEDDED_ROOT)/Library/Receipts"
	$(QUIET)mkdir -p "/tmp/$(TMP_DATA)/$(EMBEDDED_ROOT)/Library/Receipts" && echo $(DEBIAN_PACKAGE_VERSION) >"/tmp/$(TMP_DATA)/$(EMBEDDED_ROOT)/Library/Receipts/$(DEBIAN_PACKAGE_NAME)_@_$(DEBIAN_ARCH).txt"
	# write protect ordinary files
	$(QUIET)find "/tmp/$(TMP_DATA)" -type f -exec chmod -Rf go-w {} ';' || true
	# pack data.tar.gz
	$(QUIET)$(TAR) czf /tmp/$(TMP_DATA).tar.gz --owner $(ROOT) --group $(ROOT) -C "/tmp/$(TMP_DATA)" .
	$(QUIET)ls -l "/tmp/$(TMP_DATA).tar.gz"
	# create control.tar.gz
	echo "2.0" >"/tmp/$(TMP_DEBIAN_BINARY)"
	( echo "Package: $(DEBIAN_PACKAGE_NAME)"; \
	  echo "Section: $(DEBIAN_SECTION)"; \
	  echo "Priority: $(DEBIAN_PRIORITY)"; \
	  echo "Version: $(DEBIAN_PACKAGE_VERSION)"; \
	  echo "Architecture: $(DEBIAN_ARCH)"; \
	  [ "$(DEBIAN_ARCH)" != all ] && echo "Multi-Arch: same"; \
	  [ "$(DEBIAN_MAINTAINER)" ] && echo "Maintainer: $(DEBIAN_MAINTAINER)"; \
	  [ "$(DEBIAN_HOMEPAGE)" ] && echo "Homepage: $(DEBIAN_HOMEPAGE)"; \
	  [ "$(DEBIAN_SOURCE)" ] && echo "Source: $(DEBIAN_SOURCE)"; \
	  echo "Installed-Size: `du -kHs /tmp/$(TMP_DATA) | cut -f1`"; \
	  $(F); \
	  [ "$(DEBIAN_DEPENDS)" ] && echo "$(DEBIAN_DEPENDS)" | filter_dependencies "Depends:"; \
	  [ "$(DEBIAN_RECOMMENDS)" ] && echo "$(DEBIAN_RECOMMENDS)" | filter_dependencies "Recommends:"; \
	  [ "$(DEBIAN_CONFLICTS)" ] && echo "$(DEBIAN_CONFLICTS)" | filter_dependencies "Conflicts:"; \
	  [ "$(DEBIAN_REPLACES)" ] && echo "$(DEBIAN_REPLACES)" | filter_dependencies "Replaces:"; \
	  [ "$(DEBIAN_PROVIDES)" ] && echo "$(DEBIAN_PROVIDES)" | filter_dependencies "Provides:"; \
	  [ "$(DEBIAN_HEADERS)" ] && echo "$(DEBIAN_HEADERS)"; : "FIXME: allow multiple entries"; \
	  echo "Description: $(DEBIAN_DESCRIPTION)"; \
	) >"/tmp/$(TMP_CONTROL)/control"
	if [ "$(strip $(DEBIAN_CONTROL))" ]; then for i in $(DEBIAN_CONTROL); do cp $$i /tmp/$(TMP_CONTROL)/$${i##*.}; done; fi
	$(QUIET)$(TAR) czvf /tmp/$(TMP_CONTROL).tar.gz --owner $(ROOT) --group $(ROOT) -C /tmp/$(TMP_CONTROL) .
	# archive older versions - keep either binary-all or binary-${DEBIAN_ARCH} but never both
	- if [ "$(DEBIAN_ARCH)" == "all" ]; \
		then mv -f "$(DEBDIST)/binary-"*"/$(DEBIAN_PACKAGE_NAME)_"*_*".deb" "$(DEBDIST)/archive" 2>/dev/null; \
		else mv -f "$(DEBDIST)/binary-"*"/$(DEBIAN_PACKAGE_NAME)_"*"_$(DEBIAN_ARCH).deb" \
				   "$(DEBDIST)/binary-"*"/$(DEBIAN_PACKAGE_NAME)_"*"_all.deb"	\
						"$(DEBDIST)/archive" 2>/dev/null; \
	  fi; true
	- rm -rf $@	# just be sure
	ar -r -cSv $@ /tmp/$(TMP_DEBIAN_BINARY) /tmp/$(TMP_CONTROL).tar.gz /tmp/$(TMP_DATA).tar.gz
	ls -l $@
ifeq ($(OPEN_DEBIAN),true)
	open $@
endif

# should be the same as without -dev but include headers

"$(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)-dev_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb":
ifeq ($(WRAPPER_EXTENSION),framework)
	# make debian development package $(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)-dev_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb
	# FIXME: make also dependent on location (i.e. public */Frameworks/ only)
	@echo "  DEB  $(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)-dev_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb"
	$(QUIET)mkdir -p "$(DEBDIST)/binary-$(DEBIAN_ARCH)" "$(DEBDIST)/archive"
	$(QUIET)chmod -Rf u+w "/tmp/$(TMP_CONTROL)" "/tmp/$(TMP_DATA)" 2>/dev/null || true
ifneq (0,0)	#	($(TRIPLE),)
	# remove foreign architectures in /tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/ except $(TRIPLE)
	# NO - keep them all!!!
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -name '*-linux-gnu*' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -path '*/MacOS' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -path '*/php' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
ifneq ($(findstring -apple,$(TRIPLE)),-apple)
	# process multirelease framework (only for Debian)
	[ -f "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(PRODUCT_NAME)" ] || \
		ln -sf "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(PRODUCT_NAME)" || \
		: ln -sf "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/lib$(PRODUCT_NAME).so"
	( cd "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/" && \
	for NAME in "lib$(PRODUCT_NAME)-"*.so; \
	do [ "$$NAME" != "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" ] && rm -f "$$NAME"; \
	done; true )
endif # ($(findstring -apple,$(TRIPLE)),-apple)
endif # ($(TRIPLE),)
ifneq ($(findstring -apple,$(TRIPLE)),-apple)
	rm -rf "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(PRODUCT_NAME)"
	rm -rf "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(PRODUCT_NAME)"
endif
	$(QUIET)find "/tmp/$(TMP_DATA)" -name '*.dylib' -type f -perm +a+x -exec $(shell which strip) {} \;
	# take the triple of the directory where the .so is found
	$(QUIET)find "/tmp/$(TMP_DATA)" -name '*.so' -type f -perm +a+x | while read -r file; do \
		dir=$$(dirname "$$file"); \
		base=$$(basename "$$dir"); \
		$(CROSS_TOOLCHAIN)/*/usr/bin/"$${base}-strip" "$$file"; \
	done
	# create Receipts file
	$(QUIET)rm -rf "/tmp/$(TMP_DATA)/$(EMBEDDED_ROOT)/Library/Receipts"
	$(QUIET)mkdir -p /tmp/$(TMP_DATA)/$(EMBEDDED_ROOT)/Library/Receipts && echo $(DEBIAN_PACKAGE_VERSION) >/tmp/$(TMP_DATA)/$(EMBEDDED_ROOT)/Library/Receipts/$(DEBIAN_PACKAGE_NAME)-dev_@_$(DEBIAN_ARCH).txt
	# write protect and pack data.tar.gz
	$(QUIET)chmod -Rf go-w "/tmp/$(TMP_DATA)" || true
	$(QUIET)$(TAR) czf /tmp/$(TMP_DATA).tar.gz --owner $(ROOT) --group $(ROOT) -C /tmp/$(TMP_DATA) .
	$(QUIET)ls -l /tmp/$(TMP_DATA).tar.gz
	# create control.tar.gz
	echo "2.0" >"/tmp/$(TMP_DEBIAN_BINARY)"
	( echo "Package: $(DEBIAN_PACKAGE_NAME)-dev"; \
	  echo "Section: $(DEBIAN_SECTION)"; \
	  echo "Priority: extra"; \
	  echo "Version: $(DEBIAN_PACKAGE_VERSION)"; \
	  echo "Replaces: $(DEBIAN_PACKAGE_NAME)"; \
	  echo "Architecture: $(DEBIAN_ARCH)"; \
	  [ "$(DEBIAN_ARCH)" != all ] && echo "Multi-Arch: same"; \
	  [ "$(DEBIAN_MAINTAINER)" ] && echo "Maintainer: $(DEBIAN_MAINTAINER)"; \
	  [ "$(DEBIAN_HOMEPAGE)" ] && echo "Homepage: $(DEBIAN_HOMEPAGE)"; \
	  [ "$(DEBIAN_SOURCE)" ] && echo "Source: $(DEBIAN_SOURCE)"; \
	  echo "Installed-Size: `du -kHs /tmp/$(TMP_DATA) | cut -f1`"; \
	  $(F); \
	  [ "$(DEBIAN_DEPENDS)" ] && echo "$(DEBIAN_DEPENDS)" | filter_dependencies "Depends:"; \
	  [ "$(DEBIAN_RECOMMENDS)" ] && echo "$(DEBIAN_RECOMMENDS)" | filter_dependencies "Recommends:"; \
	  echo "Description: $(DEBIAN_DESCRIPTION)"; \
	) >"/tmp/$(TMP_CONTROL)/control"
	if [ "$(strip $(DEBIAN_CONTROL))" ]; then for i in $(DEBIAN_CONTROL); do cp $$i /tmp/$(TMP_CONTROL)/$${i##*.}; done; fi
	$(QUIET)$(TAR) czvf /tmp/$(TMP_CONTROL).tar.gz $(DEBIAN_CONTROL) --owner $(ROOT) --group $(ROOT) -C /tmp/$(TMP_CONTROL) .
	- if [ "$(DEBIAN_ARCH)" == "all" ]; \
		then mv -f "$(DEBDIST)/binary-"*"/$(DEBIAN_PACKAGE_NAME)-dev_"*_*".deb" "$(DEBDIST)/archive" 2>/dev/null; \
		else mv -f "$(DEBDIST)/binary-"*"/$(DEBIAN_PACKAGE_NAME)-dev_"*"_$(DEBIAN_ARCH).deb" \
				   "$(DEBDIST)/binary-"*"/$(DEBIAN_PACKAGE_NAME)-dev_"*"_all.deb"	\
						"$(DEBDIST)/archive" 2>/dev/null; \
	  fi
	- rm -rf $@	# just be sure
	ar -r -cSv $@ /tmp/$(TMP_DEBIAN_BINARY) /tmp/$(TMP_CONTROL).tar.gz /tmp/$(TMP_DATA).tar.gz
	ls -l $@
ifeq ($(OPEN_DEBIAN),true)
	open $@
endif
else
	# no development version
endif # ($(WRAPPER_EXTENSION),framework)

# should be the same as -dev except stripping

"$(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)-dbg_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb":
ifeq ($(WRAPPER_EXTENSION),framework)
	# make debian debugging package $(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)-dbg_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb
	# FIXME: make also dependent on location (i.e. public */Frameworks/ only)
	@echo "  DEB  $(DEBDIST)/binary-$(DEBIAN_ARCH)/$(DEBIAN_PACKAGE_NAME)-dbg_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_ARCH).deb"
	$(QUIET)mkdir -p "$(DEBDIST)/binary-$(DEBIAN_ARCH)" "$(DEBDIST)/archive"
ifneq (0,0)	#	($(TRIPLE),)
	# remove foreign architectures in /tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/ except $(TRIPLE)
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -name '*-linux-gnu*' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -path '*/MacOS' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
	find "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/" -maxdepth 1 "(" -path '*/php' ! -name "$(T)" ")" -prune -print -exec rm -rf {} ";"
ifneq ($(findstring -apple,$(TRIPLE)),-apple)
	# process multirelease framework (only for Debian)
	[ -f "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(PRODUCT_NAME)" ] || \
		ln -sf "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(PRODUCT_NAME)" || \
		: ln -sf "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/lib$(PRODUCT_NAME).so"
	( cd "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/" && \
	for NAME in "lib$(PRODUCT_NAME)-"*.so; \
	do [ "$$NAME" != "lib$(PRODUCT_NAME)-$(DEBIAN_RELEASE).so" ] && rm -f "$$NAME"; \
	done; true )
endif # ($(findstring -apple,$(TRIPLE)),-apple)
endif # ($(TRIPLE),)
ifneq ($(findstring -apple,$(TRIPLE)),-apple)
	rm -rf "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(CONTENTS)/$(PRODUCT_NAME)"
	rm -rf "/tmp/$(TMP_DATA)/$(TARGET_INSTALL_PATH)/$(NAME_EXT)/$(PRODUCT_NAME)"
endif
	# create Receipts file
	$(QUIET)rm -rf "/tmp/$(TMP_DATA)/$(EMBEDDED_ROOT)/Library/Receipts"
	$(QUIET)chmod -Rf u+w "/tmp/$(TMP_CONTROL)" "/tmp/$(TMP_DATA)" 2>/dev/null || true
	$(QUIET)mkdir -p /tmp/$(TMP_DATA)/$(EMBEDDED_ROOT)/Library/Receipts && echo $(DEBIAN_PACKAGE_VERSION) >/tmp/$(TMP_DATA)/$(EMBEDDED_ROOT)/Library/Receipts/$(DEBIAN_PACKAGE_NAME)-dbg_@_$(DEBIAN_ARCH).txt
	# write protect and pack data.tar.gz
	$(QUIET)chmod -Rf go-w "/tmp/$(TMP_DATA)" || true
	$(QUIET)$(TAR) czf /tmp/$(TMP_DATA).tar.gz --owner $(ROOT) --group $(ROOT) -C /tmp/$(TMP_DATA) .
	$(QUIET)ls -l /tmp/$(TMP_DATA).tar.gz
	# create control.tar.gz
	echo "2.0" >"/tmp/$(TMP_DEBIAN_BINARY)"
	( echo "Package: $(DEBIAN_PACKAGE_NAME)-dbg"; \
	  echo "Section: $(DEBIAN_SECTION)"; \
	  echo "Priority: extra"; \
	  echo "Version: $(DEBIAN_PACKAGE_VERSION)"; \
	  echo "Replaces: $(DEBIAN_PACKAGE_NAME)"; \
	  echo "Architecture: $(DEBIAN_ARCH)"; \
	  [ "$(DEBIAN_ARCH)" != all ] && echo "Multi-Arch: same"; \
	  [ "$(DEBIAN_MAINTAINER)" ] && echo "Maintainer: $(DEBIAN_MAINTAINER)"; \
	  [ "$(DEBIAN_HOMEPAGE)" ] && echo "Homepage: $(DEBIAN_HOMEPAGE)"; \
	  [ "$(DEBIAN_SOURCE)" ] && echo "Source: $(DEBIAN_SOURCE)"; \
	  echo "Installed-Size: `du -kHs /tmp/$(TMP_DATA) | cut -f1`"; \
	  $(F); \
	  [ "$(DEBIAN_DEPENDS)" ] && echo "$(DEBIAN_DEPENDS)" | filter_dependencies "Depends:"; \
	  [ "$(DEBIAN_RECOMMENDS)" ] && echo "$(DEBIAN_RECOMMENDS)" | filter_dependencies "Recommends:"; \
	  echo "Description: $(DEBIAN_DESCRIPTION)"; \
	) >"/tmp/$(TMP_CONTROL)/control"
	if [ "$(strip $(DEBIAN_CONTROL))" ]; then for i in $(DEBIAN_CONTROL); do cp $$i /tmp/$(TMP_CONTROL)/$${i##*.}; done; fi
	$(QUIET)$(TAR) czf /tmp/$(TMP_CONTROL).tar.gz $(DEBIAN_CONTROL) --owner $(ROOT) --group $(ROOT) -C /tmp/$(TMP_CONTROL) .
	- if [ "$(DEBIAN_ARCH)" == "all" ]; \
		then mv -f "$(DEBDIST)/binary-"*"/$(DEBIAN_PACKAGE_NAME)-dbg_"*_*".deb" "$(DEBDIST)/archive" 2>/dev/null; \
		else mv -f "$(DEBDIST)/binary-"*"/$(DEBIAN_PACKAGE_NAME)-dbg_"*"_$(DEBIAN_ARCH).deb" \
				   "$(DEBDIST)/binary-"*"/$(DEBIAN_PACKAGE_NAME)-dbg_"*"_all.deb"	\
						"$(DEBDIST)/archive" 2>/dev/null; \
	  fi
	- rm -rf $@	# just be sure
	$(QUIET)ar -r -cSv $@ /tmp/$(TMP_DEBIAN_BINARY) /tmp/$(TMP_CONTROL).tar.gz /tmp/$(TMP_DATA).tar.gz
	$(QUIET)ls -l $@
ifeq ($(OPEN_DEBIAN),true)
	@open $@
endif
else
	# no debug version
endif # ($(WRAPPER_EXTENSION),framework)

# this runs in outer Makefile
# which means that DEBIAN_ARCH is not well defined!
D=$(shell dirname $$(dirname $(DEBDIST)))

SUITE=$(DARWIN)
ifeq ($(SUITE),)
SUITE=$(DEBIAN_RELEASE)
endif

LINK_ARCH=$(DEBIAN_INSTALL_ARCH)
# FIXME: make LINK_ARCH=MacOS for Apple...

ifeq ($(WRAPPER_EXTENSION),framework)
# install variant with headers so that we can link other frameworks against the latest version and debug if needed
VARIANT=-dbg
else
VARIANT=
endif

install_local:
	# INSTALL: $(INSTALL) - local on $(DEBIAN_INSTALL_ARCH)
ifeq ($(INSTALL),true)
	# PACKAGE: $(PACKAGE)
	# DPKG: $(DPKG)
	# SUDO_ASKPASS: $(SUDO_ASKPASS)
	# DEBIAN_PACKAGE_NAME: $(DEBIAN_PACKAGE_NAME)
	# VARIANT: $(VARIANT)
	# this runs in outer Makefile, i.e. DEBIAN_ARCH and DEBIAN_PACKAGE_VERSION are not well defined!
	$(QUIET)- 	for PKG in \
			$(D)/$(SUITE)/$(DEBIAN_AREA)/binary-all/$(DEBIAN_PACKAGE_NAME)$(VARIANT)_$(DEBIAN_PACKAGE_VERSION)_all.deb \
			$(D)/$(SUITE)/$(DEBIAN_AREA)/binary-$(DEBIAN_INSTALL_ARCH)/$(DEBIAN_PACKAGE_NAME)$(VARIANT)_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_INSTALL_ARCH).deb \
			$(D)/staging/$(DEBIAN_AREA)/binary-all/$(DEBIAN_PACKAGE_NAME)$(VARIANT)_$(DEBIAN_PACKAGE_VERSION)_all.deb \
			$(D)/staging/$(DEBIAN_AREA)/binary-$(DEBIAN_INSTALL_ARCH)/$(DEBIAN_PACKAGE_NAME)$(VARIANT)_$(DEBIAN_PACKAGE_VERSION)_$(DEBIAN_INSTALL_ARCH).deb ; \
			do [ -r "$$PKG" ] && break; done; \
		[ -x "$(DPKG)" -a -r "$$PKG" ] && echo "  DPKG  $$PKG" && export SUDO_ASKPASS="$(SUDO_ASKPASS)" && $(DPKG) -i "$$PKG" && echo +++ installed "$$PKG" +++ \
		||	{ echo "  COPY  $(PKG)/$(NAME_EXT)"; \
			[ -x "$(PKG)/../$(PRODUCT_NAME)" ] && echo "  NAME  $(PRODUCT_NAME)" && cp -f "$(PKG)/../$(PRODUCT_NAME)" "$(PKG)/$(NAME_EXT)/$(PRODUCT_NAME)"; \
			if [ -d "$(PKG)" ] ; then echo "  COPY  $(PKG)/$(NAME_EXT) to $(HOST_INSTALL_PATH)" && rsync -avz --exclude .svn --exclude .DS_Store "$(PKG)/$(NAME_EXT)" "$(HOST_INSTALL_PATH)" && (pwd; chmod -Rf u+w '$(HOST_INSTALL_PATH)/$(NAME_EXT)' 2>/dev/null); fi; \
			[ "$(DEBIAN_RAW_FILES)" ] && echo "  COPY  raw files to $(HOST_INSTALL_PATH)/$(DEBIAN_RAW_PREFIX)" && $(TAR) cf - --exclude .DS_Store --exclude .svn -C $(PWD)/$(DEBIAN_RAW_SUBDIR) $(DEBIAN_RAW_FILES) | (cd "$(HOST_INSTALL_PATH)/$(DEBIAN_RAW_PREFIX)" && $(TAR) xvf -); \
			if [ "$(WRAPPER_EXTENSION)" == "" -a -x "$(HOST_INSTALL_PATH)/bin/MacOS/$(PRODUCT_NAME)" ] ; then echo "  LNK "; mkdir -p "$(HOST_INSTALL_PATH)/bin/"; ln -sf "MacOS/$(PRODUCT_NAME)" "$(HOST_INSTALL_PATH)/bin/$(PRODUCT_NAME)"; fi; \
			}
else
	# don't install locally
endif

# can we have a mode where we don't run but deploy to the runnable device only?
# maybe RUN=true DEPLOY=true RUN_CMD=:
ifeq ($(RUN),true)
# to run device only
DEVICELIST:=-r
DEPLOY := true
# this one could strip off architectures different from the one to download
else
# to all devices
# FIXME: to all reachable devices?
DEVICELIST:=-n
endif

# FIXME: SUITE may be undefined this way for Darwin because there is no /etc/os-release!

deploy_remote:
ifeq ($(DEPLOY),true)
	- [ -s "$(DOWNLOAD_TOOL)" ] && $(DOWNLOAD_TOOL) $(DEVICELIST) | while read DEV NAME; \
		do \
		if [ ! "$(DEVICE)" -o "$(DEVICE)" == "$$NAME" ]; then \
			echo "  DEST $$NAME"; \
			ARCH=$$($(DOWNLOAD_TOOL) $$DEV dpkg --print-architecture </dev/null); \
			[ "$$ARCH" ] || continue; \
			SUITE=$$($(DOWNLOAD_TOOL) $$DEV fgrep VERSION= /etc/os-release </dev/null 2>/dev/null | sed 's/.*(\(.*\)).*/\1/' ); \
			[ "$$SUITE" ] || SUITE=darwin$$($(DOWNLOAD_TOOL) $$DEV uname -r | cut -d . -f 1); \
			echo looking up $(DEBIAN_PACKAGE_NAME).deb for $$ARCH and $$SUITE; \
			for PKG in $(D)/$$SUITE/$(DEBIAN_AREA)/binary-all/$(DEBIAN_PACKAGE_NAME)_$(DEBIAN_PACKAGE_VERSION)_all.deb \
					   $(D)/$$SUITE/$(DEBIAN_AREA)/binary-$$ARCH/$(DEBIAN_PACKAGE_NAME)_$(DEBIAN_PACKAGE_VERSION)_$$ARCH.deb \
					   $(D)/staging/$(DEBIAN_AREA)/binary-all/$(DEBIAN_PACKAGE_NAME)_$(DEBIAN_PACKAGE_VERSION)_all.deb \
					   $(D)/staging/$(DEBIAN_AREA)/binary-$$ARCH/$(DEBIAN_PACKAGE_NAME)_$(DEBIAN_PACKAGE_VERSION)_$$ARCH.deb; \
				do [ -r "$$PKG" ] && break; done; \
			if [ -r "$$PKG" ]; then \
				BASE=$$(basename "$$PKG"); \
				echo "  COPY $$PKG to /tmp/$$BASE"; \
				$(DOWNLOAD_TOOL) $$DEV cat ">/tmp/$$BASE" <"$$PKG" || echo --- copy failed on $$NAME ---; \
				echo "  DPKG /tmp/$$BASE"; \
				case "$$SUITE" in \
					wheezy | jessie ) $(DOWNLOAD_TOOL) $$DEV dpkg -i /tmp/$$BASE </dev/null || echo --- installation failed on $$NAME ---;; \
					* ) $(DOWNLOAD_TOOL) $$DEV apt-get install /tmp/$$BASE </dev/null || echo --- installation failed on $$NAME ---;; \
				esac; \
			fi; \
		fi; \
		done
endif
	# done deploy_remote

launch_remote:
ifeq ($(DEPLOY),true)
ifeq ($(RUN),true)
ifeq ($(WRAPPER_EXTENSION),app)
	@echo launch_remote
	# DEPLOY: $(DEPLOY)
	# RUN: $(RUN)
	# RUN_CMD: $(RUN_CMD)
	#
	# try to launch deployed Application using local Xquartz as a remote display
	@-rm -rf /tmp/.X0-lock /tmp/.X11-unix 2>/dev/null | true
	@-[ "$$(pgrep Xquartz)" ] || ( defaults write org.macosforge.xquartz.X11 nolisten_tcp 0 && open -a Xquartz && sleep 5 && export DISPLAY=localhost:0.0 && $(XHOST_TOOL) + ) || true
	"$(DOWNLOAD_TOOL)" "$(shell $(DOWNLOAD_TOOL) -r)" "cd; : set; : export QuantumSTEP=$(EMBEDDED_ROOT); : export PATH=\$$PATH:$(EMBEDDED_ROOT)/usr/bin; : export LOGNAME=$(LOGNAME); : export NSLog=yes; : export HOST=\$$(expr \"\$$SSH_CONNECTION\" : '\\(.*\\) .* .* .*'); : export DISPLAY=\$$HOST:0.0; : set; qsx $(RUN_CMD) $(PRODUCT_NAME)" || echo failed to run
# old...	"cd; set; export QuantumSTEP=$(EMBEDDED_ROOT); export PATH=\$$PATH:$(EMBEDDED_ROOT)/usr/bin; export LOGNAME=$(LOGNAME); export NSLog=yes; export HOST=\$$(expr \"\$$SSH_CONNECTION\" : '\\(.*\\) .* .* .*'); export DISPLAY=\$$HOST:0.0; set; export EXECUTABLE_PATH=Contents/$(TRIPLE); cd '$(TARGET_INSTALL_PATH)' && $(RUN_CMD) '$(PRODUCT_NAME)' $(RUN_OPTIONS)"
	@echo launch_remote done
endif
endif
endif
	# done launch_remote

# generic bundle rule

# FIXME: use dependencies to link only if any object file has changed

# replace this by make_binary and make_bundle

# link headers of framework

bundle:
	@echo "  BUNDLE $(PKG)"
	# TRIPLE: $(TRIPLE)
	# SO: $(SO)
ifeq ($(WRAPPER_EXTENSION),framework)
	# create bundle $(PKG)/$(NAME_EXT)
	@[ ! -L "$(PKG)/$(NAME_EXT)/$(CONTENTS)" -a -d "$(PKG)/$(NAME_EXT)/$(CONTENTS)" ] && rm -rf "$(PKG)/$(NAME_EXT)/$(CONTENTS)" || echo nothing to remove # remove directory
	@rm -f "$(PKG)/$(NAME_EXT)/$(CONTENTS)" # remove symlink
	@(mkdir -p "$(PKG)/$(NAME_EXT)/Versions/$(FRAMEWORK_VERSION)" && ln -sf $(FRAMEWORK_VERSION) "$(PKG)/$(NAME_EXT)/$(CONTENTS)")	# link Current to -> $(FRAMEWORK_VERSION)
	# symlink $(PKG)/$(NAME_EXT)/$(PRODUCT_NAME)
	@rm -f "$(PKG)/$(NAME_EXT)/$(PRODUCT_NAME)"; ln -sf "Versions/Current/$(EXECUTABLE_NAME)" "$(PKG)/$(NAME_EXT)/$(PRODUCT_NAME)"
	@rm -f "$(PKG)/$(NAME_EXT)/Headers"; ln -sf "Versions/Current/Headers" "$(PKG)/$(NAME_EXT)/Headers"
	@rm -f "$(PKG)/$(NAME_EXT)/Modules"; ln -sf "Versions/Current/Modules" "$(PKG)/$(NAME_EXT)/Modules"
	@rm -f "$(PKG)/$(NAME_EXT)/Resources"; ln -sf "Versions/Current/Resources" "$(PKG)/$(NAME_EXT)/Resources"
endif
	@echo bundle created

# find common header prefix (if any)
HPREFIX=$(shell for FILE in $(HEADERSRC); \
do DIR="$$(dirname "$$FILE")/"; \
	if [ "$$first" != "no" ]; \
	then PREFIX="$${DIR\#./}"; \
	else while [ "$$PREFIX" -a "$${DIR\#$$PREFIX}" == "$$DIR" ]; \
		do PREFIX="$$(dirname "$$PREFIX")/"; PREFIX="$${PREFIX\#./}"; \
		done ; \
	fi ; \
	first=no; \
done ; echo "$$PREFIX")

headers:
	@echo "  HDR  $(PKG)/$(NAME_EXT)/$(CONTENTS)/Headers"
ifneq ($(TRIPLE),unknown-linux-gnu)
	# create headers $(PKG)/$(NAME_EXT)/$(CONTENTS)/Headers
ifeq ($(WRAPPER_EXTENSION),framework)
ifneq ($(strip $(HEADERSRC)),)
	$(QUIET)- (mkdir -p "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Headers" && $(TAR) -cf - --transform='s|$(HPREFIX)||' $(HEADERSRC) | (cd "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Headers" && $(TAR) xf -) )	# copy headers keeping subdirectory structure
endif
#ifeq ($(DEBIAN_RELEASE),none)
#	$(QUIET)- (mkdir -p "$(EXEC)/Headers" && rm -f $(HEADERS) && ln -sf ../../Headers "$(HEADERS)")	# link to Headers to find <Framework/File.h>
#else
#	$(QUIET)- (mkdir -p "$(EXEC)/Headers" && rm -f $(HEADERS) && ln -sf ../../../../Headers "$(HEADERS)")	# link to Headers to find <Framework/File.h>
#endif
	$(QUIET)- (mkdir -p "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Headers$(LNK)"; rm -f "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Headers$(LNK)/$(PRODUCT_NAME)" && ln -sf ../Headers "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Headers$(LNK)/$(PRODUCT_NAME)")	# link to Headers to find <Framework/File.h>
endif
ifeq ($(findstring -apple,$(TRIPLE)),-apple)
# only needed if there are any sources
ifneq ($(strip $(SRCOBJECTS)),)	# empty SOURCES always results in a single space character
# always use system frameworks and make nested frameworks "flat"
	$(QUIET)mkdir -p $(TTT)
	$(QUIET)- : this is broken find /System/Library/Frameworks -type d -name '*.framework' | while read fwk; \
	  do \
	      echo rm -f $(TTT)/$$(basename $${fwk%.framework}); \
		  echo ln -sf $${fwk}/Versions/Current/Headers $(TTT)/$$(basename $${fwk%.framework}) \
	  ; done
endif
endif
endif
	@echo headers created

resources: bundle
	@echo "  RSRC $(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources"
ifneq ($(TRIPLE),unknown-linux-gnu)
	chmod -Rf u+w "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/" 2>/dev/null || true # unprotect resources
# copy resources to $(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources
ifneq ($(WRAPPER_EXTENSION),)
ifneq ($(WRAPPER_EXTENSION),framework)
	@echo "  RADD $(INFOPLISTS) $(RESOURCES)"
# included resources $(INFOPLISTS) $(RESOURCES)
	$(QUIET)- mkdir -p "$(PKG)/$(NAME_EXT)/$(CONTENTS)"
ifneq ($(strip $(INFOPLISTS)),)
# should reject multiple Info.plists
# should expand ${EXECUTABLE_NAME} and other macros!
	$(QUIET)- sed 's/$${EXECUTABLE_NAME}/$(EXECUTABLE_NAME)/g; s/$${MACOSX_DEPLOYMENT_TARGET}/10.0/g; s/$${PRODUCT_NAME:rfc1034identifier}/$(PRODUCT_NAME)/g; s/$${PRODUCT_NAME:identifier}/$(PRODUCT_NAME)/g; s/$${PRODUCT_NAME}/$(PRODUCT_NAME)/g; s/$$(PRODUCT_BUNDLE_IDENTIFIER)/$(PRODUCT_BUNDLE_IDENTIFIER)/g' <"$(INFOPLISTS)" >"$(PKG)/$(NAME_EXT)/$(CONTENTS)/Info.plist"
else
	@echo "  INFO default Info.plist"
# create a default Info.plist
	echo "Error: missing Info.plist - creating a default"
	- (echo "CFBundleName = $(PRODUCT_NAME);"; echo "CFBundleExecutable = $(EXECUTABLE_NAME);"; echo "NSPrincipalClass = NSApplication;"; ) >"$(PKG)/$(NAME_EXT)/$(CONTENTS)/Info.plist"
endif
else
# included resources $(INFOPLISTS) $(RESOURCES)
	@echo "  RADD $(INFOPLISTS) $(RESOURCES)"
	$(QUIET)- mkdir -p "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources"
ifneq ($(strip $(INFOPLISTS)),)
# should reject multiple Info.plists
# should expand ${EXECUTABLE_NAME} and other macros!
	$(QUIET)- sed 's/$${EXECUTABLE_NAME}/$(EXECUTABLE_NAME)/g; s/$${MACOSX_DEPLOYMENT_TARGET}/10.0/g; s/$${PRODUCT_NAME:rfc1034identifier}/$(PRODUCT_NAME)/g; s/$${PRODUCT_NAME:identifier}/$(PRODUCT_NAME)/g; s/$${PRODUCT_NAME}/$(PRODUCT_NAME)/g; s/$$(PRODUCT_BUNDLE_IDENTIFIER)/$(PRODUCT_BUNDLE_IDENTIFIER)/g' <"$(INFOPLISTS)" >"$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/Info.plist"
else
# create a default Info.plist
	@echo "  INFO default Info.plist"
	echo "Error: missing Info.plist - creating a default"
	- (echo "CFBundleName = $(PRODUCT_NAME);"; echo "CFBundleExecutable = $(EXECUTABLE_NAME);"; echo "NSPrincipalClass = NSApplication;"; ) >"$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/Info.plist"
endif
endif
ifneq ($(strip $(RESOURCES)),)
	$(QUIET)- mkdir -p "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources"
#	- cp $(RESOURCES) "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/"  # copy resources
	unset SWIFT_DEBUG_INFORMATION_FORMAT SWIFT_DEBUG_INFORMATION_VERSION; \
	for resource in $(RESOURCES); \
	do \
	(cd $$(dirname "$$resource") && $(TAR) cf - -h --exclude .DS_Store --exclude .git --exclude .svn $$(basename "$$resource")) | (cd "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/" && $(TAR) xvf - ); \
	done;
# convert any xib to nib
	find "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/" -name '*.xib' -print -exec sh -c 'echo "  XIB2NIB {}"; $(IBTOOL) --compile "$$(dirname {})/$$(basename {} .xib).nib" "{}"' ';' -delete
endif
endif
# chmod -R a-w "$(PKG)/$(NAME_EXT)/$(CONTENTS)/Resources/"* 2>/dev/null || true	# write protect resources - should exclude Info.plist...
endif
	@echo resources created

ifeq ($(TRIPLE),php)
"$(BINARY)":: bundle headers $(PHPOBJECTS)
	# rule BINARY: "$(BINARY)"
ifneq ($(strip $(PHPSRCS)),)
	# PHPSRCS: $(PHPSRCS)
	# PHPOBJECTS: $(PHPOBJECTS)
	# can be removed later
	for PHPSRC in $(PHPSRCS); \
	do \
		if [ -r "$$PHPSRC" ]; \
		then \
			mkdir -p "$(PKG)/$(NAME_EXT)/$(CONTENTS)/php" && \
			$(PHP) -l "$$PHPSRC" && \
			chmod -Rf u+w "$(PKG)/$(NAME_EXT)/$(CONTENTS)/php/"; \
			cp -pf "$$PHPSRC" "$(PKG)/$(NAME_EXT)/$(CONTENTS)/php/" && \
			: cp -pf "$$PHPSRC" "$(BINARY)" && \
			chmod -R go-w "$(PKG)/$(NAME_EXT)/$(CONTENTS)/php/"; \
		fi; \
		done
	# we need to fake a binary for the Makefile rule
	#chmod -Rf u+w "$(PKG)/$(NAME_EXT)/$(CONTENTS)/php/"; \
	#echo "<?php ?>" >"$(BINARY)"; \
	#chmod -R a-w "$(PKG)/$(NAME_EXT)/$(CONTENTS)/php/";
	chmod -Rf u+w "$(PKG)/$(NAME_EXT)/$(CONTENTS)/php/"
	# assume we have compiled PHPSRCS -> PHPOBJECTS by rule
	@mkdir -p "$(EXEC)"
	rm -f "$(BINARY)"
	$(PHP) -d phar.readonly=0 -r '$$pharFile=$$argv[1]; \
	if(file_exists($$pharFile)) unlink($$pharFile); \
	$$phar=new Phar($$pharFile); \
	$$phar->startBuffering(); \
	$$defaultStub=$$phar->createDefaultStub("$(PRODUCT_NAME).php", "$(PRODUCT_NAME).php"); \
	for($$i=2;$$i<$$argc;$$i++) $$phar->addfile($$argv[$$i], ltrim(basename($$argv[$$i], ".o").".php", "+")); \
	$$stub="#!/usr/bin/env php \n".$$defaultStub; \
	$$phar->setStub($$stub); \
	$$phar->stopBuffering(); \
	$$phar->compressFiles(Phar::GZ); \
	' "$(BINARY).phar" $(PHPOBJECTS) && chmod 0555 "$(BINARY).phar" && mv "$(BINARY).phar" "$(BINARY)"
	$(PHAR) list -f "$(BINARY)"
endif	# ($(strip $(PHPSRCS)),)
endif	# ($(TRIPLE),php)

ifneq ($(TRIPLE),php)
"$(BINARY)":: bundle headers $(OBJECTS)
	# rule BINARY: "$(BINARY)"
ifneq ($(OBJECTS),)
	# link for $(ARCH): $(SRCOBJECTS) -> $(OBJECTS) -> $(BINARY)
	@mkdir -p "$(EXEC)"
	$(LD) $(LDFLAGS) -o "$(BINARY)" $(OBJECTS) $(LIBRARIES)
	$(NM) -u "$(BINARY)"
	# linked.
ifeq ($(WRAPPER_EXTENSION),)	# command line tool
	- rm -f "$(PKG)/$(NAME_EXT)/$(CONTENTS)/$(EXECUTABLE_NAME)"
	# link is no longer needed since we assume /usr/bin/$(TRIPLE) to come in the $PATH before /usr/bin
	# - ln -sf "$(TRIPLE)/$(EXECUTABLE_NAME)" "$(PKG)/$(NAME_EXT)/$(CONTENTS)/$(EXECUTABLE_NAME)"	# create link to current architecture
else ifeq ($(WRAPPER_EXTENSION),framework)	# framework
	# link shared library for frameworks
	- rm -f "$(PKG)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(EXECUTABLE_NAME)"
ifeq ($(findstring -apple,$(TRIPLE)),-apple)	# framework has no real MacOS subdirectory but we symlink into it
	# fix $(PKG)/$(NAME_EXT)/Versions/Current/$(TRIPLE) /$(EXECUTABLE_NAME)
	rm -rf "$(PKG)/$(NAME_EXT)/Versions/Current/$(T)"
	mkdir -p "$(PKG)/$(NAME_EXT)/Versions/Current/$(T)"
	ln -sf "../$(EXECUTABLE_NAME)" "$(PKG)/$(NAME_EXT)/$(CONTENTS)/$(T)/$(EXECUTABLE_NAME)"	# create link to MacOS version
	ln -sf "$(EXECUTABLE_NAME)" "$(PKG)/$(NAME_EXT)/$(CONTENTS)/$(T)/lib$(EXECUTABLE_NAME).dylib"	# create link to MacOS version
endif	# ($(findstring -apple,$(TRIPLE)),-apple)
else # other wrapper extensions
# .app does not need this but what about generic (non-framework) bundles?
#	- ln -sf "lib$(EXECUTABLE_NAME).$(SO)" "$(PKG)/$(NAME_EXT)/$(CONTENTS)/$(TRIPLE)/$(EXECUTABLE_NAME)"	# create libXXX.so entry for ldconfig
endif	# ($(WRAPPER_EXTENSION),) / ($(WRAPPER_EXTENSION),framework)
endif	# ($(OBJECTS),)
endif	# ($(TRIPLE),php)

"$(EXEC)":: bundle headers resources
	# BASE_OS: $(BASE_OS)
	# TOOLCHAIN: $(TOOLCHAIN)
	# TRIPLE: $(TRIPLE)
	# TTT: $(TTT)
	# INCLUDES: $(INCLUDES)
	# SOURCES: $(SOURCES)
	# SRCOBJECTS: $(SRCOBJECTS)
	# OBJCSRCS: $(OBJCSRCS)
	# FRAMEWORKS: $(FRAMEWORKS)
	# CSRCS: $(CSRCS)
	# LEXSRCS: $(LEXSRCS)
	# YACCSRCS: $(YACCSRCS)
	# PHPSRCS: $(PHPSRCS)
	# OBJECTS: $(OBJECTS)
	# PHPOBJECTS: $(PHPOBJECTS)
	# FMWKS: $(FMWKS)
	# LIBS: $(LIBS)
	# BINARY: $(BINARY)
	# RESOURCES: $(RESOURCES)
	# HEADERS: $(HEADERSRC)
	# INFOPLISTS: $(INFOPLISTS)
	@echo prerequisites for "$(EXEC)" created

# EOF
