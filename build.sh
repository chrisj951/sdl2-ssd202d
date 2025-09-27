#!/bin/bash
set -e

TARGET_DIR=/output
SDL_VERSION=2.28.5
FREETYPE_VERSION=2.13.2
SDL_TTF_VERSION=2.22.0

# Clean output folder
rm -rf $TARGET_DIR/*
mkdir -p $TARGET_DIR

JOBS=$(nproc)

########################################
# 1. Build SDL2
########################################
if [ ! -d SDL2-$SDL_VERSION ]; then
    wget https://github.com/libsdl-org/SDL/releases/download/release-$SDL_VERSION/SDL2-$SDL_VERSION.tar.gz
    tar xf SDL2-$SDL_VERSION.tar.gz
fi

cd SDL2-$SDL_VERSION
./configure \
    --host=arm-linux-gnueabihf \
    --prefix=$TARGET_DIR \
    --disable-video-opengl \
    --disable-video-opengles \
    --disable-video-vulkan \
    --disable-video-wayland \
    --disable-video-x11 \
    --disable-video-kmsdrm \
    --disable-alsa \
    --disable-pulseaudio \
    CFLAGS="-march=armv7-a -mfloat-abi=hard -mfpu=neon"

make -j$JOBS
make install
cd ..

########################################
# 2. Build freetype
########################################
if [ ! -d freetype-$FREETYPE_VERSION ]; then
    wget https://download.savannah.gnu.org/releases/freetype/freetype-$FREETYPE_VERSION.tar.gz
    tar xf freetype-$FREETYPE_VERSION.tar.gz
fi

cd freetype-$FREETYPE_VERSION
./configure \
    --host=arm-linux-gnueabihf \
    --prefix=$TARGET_DIR \
    --with-png=no \
    --with-bzip2=no \
    --with-zlib=no
make -j$JOBS
make install
cd ..

########################################
# 3. Build SDL2_ttf
########################################
if [ ! -d SDL2_ttf-$SDL_TTF_VERSION ]; then
    wget https://github.com/libsdl-org/SDL_ttf/releases/download/release-$SDL_TTF_VERSION/SDL2_ttf-$SDL_TTF_VERSION.tar.gz
    tar xf SDL2_ttf-$SDL_TTF_VERSION.tar.gz
fi

cd SDL2_ttf-$SDL_TTF_VERSION
PKG_CONFIG_PATH=$TARGET_DIR/lib/pkgconfig \
./configure \
    --host=arm-linux-gnueabihf \
    --prefix=$TARGET_DIR
make -j$JOBS
make install
cd ..

########################################
# Verify result
########################################
echo "Build finished. SDL2 libraries installed to $TARGET_DIR/lib:"
ls -l $TARGET_DIR/lib
