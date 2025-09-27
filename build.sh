#!/bin/bash
set -e

TARGET_DIR=/output
JOBS=$(nproc)

# Versions
SDL_VERSION=2.28.5
FREETYPE_VERSION=2.13.2
SDL_TTF_VERSION=2.22.0
ZLIB_VERSION=1.3.1
LIBPNG_VERSION=1.6.43
LIBJPEG_VERSION=9e
SDL_IMAGE_VERSION=2.8.2

# Clean output
rm -rf $TARGET_DIR/*
mkdir -p $TARGET_DIR

########################################
# Helper function to fetch and extract
########################################
fetch_and_extract() {
    local url=$1
    local archive=$(basename "$url")
    if [ ! -f "$archive" ]; then
        wget "$url"
    fi
    tar xf "$archive"
}

########################################
# 1. Build SDL2
########################################
fetch_and_extract https://github.com/libsdl-org/SDL/releases/download/release-$SDL_VERSION/SDL2-$SDL_VERSION.tar.gz
cd SDL2-$SDL_VERSION
./configure \
    --host=arm-linux-gnueabihf \
    --build=x86_64-pc-linux-gnu \
    --prefix=$TARGET_DIR \
    ac_cv_func_malloc_0_nonnull=yes \
    ac_cv_func_realloc_0_nonnull=yes \
    ac_cv_func_memcmp=yes \
    ac_cv_func_memcpy=yes \
    ac_cv_func_memmove=yes \
    --enable-video-fbcon \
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
# 2. Build zlib
########################################
fetch_and_extract https://zlib.net/zlib-$ZLIB_VERSION.tar.gz
cd zlib-$ZLIB_VERSION
CC=arm-linux-gnueabihf-gcc ./configure --prefix=$TARGET_DIR
make -j$JOBS
make install
cd ..

########################################
# 3. Build libpng
########################################
fetch_and_extract https://download.sourceforge.net/libpng/libpng-$LIBPNG_VERSION.tar.gz
cd libpng-$LIBPNG_VERSION
PKG_CONFIG_PATH=$TARGET_DIR/lib/pkgconfig \
CPPFLAGS="-I$TARGET_DIR/include" \
LDFLAGS="-L$TARGET_DIR/lib" \
./configure --host=arm-linux-gnueabihf --prefix=$TARGET_DIR
make -j$JOBS
make install
cd ..

########################################
# 4. Build libjpeg
########################################
fetch_and_extract http://ijg.org/files/jpegsrc.v$LIBJPEG_VERSION.tar.gz
cd jpeg-$LIBJPEG_VERSION
CC=arm-linux-gnueabihf-gcc ./configure --host=arm-linux-gnueabihf --prefix=$TARGET_DIR
make -j$JOBS
make install
cd ..

########################################
# 5. Build freetype
########################################
fetch_and_extract https://download.savannah.gnu.org/releases/freetype/freetype-$FREETYPE_VERSION.tar.gz
cd freetype-$FREETYPE_VERSION
PKG_CONFIG_PATH=$TARGET_DIR/lib/pkgconfig \
CPPFLAGS="-I$TARGET_DIR/include" \
LDFLAGS="-L$TARGET_DIR/lib" \
./configure --host=arm-linux-gnueabihf --prefix=$TARGET_DIR --with-png=yes
make -j$JOBS
make install
cd ..

########################################
# 6. Build SDL2_image
########################################
fetch_and_extract https://github.com/libsdl-org/SDL_image/releases/download/release-$SDL_IMAGE_VERSION/SDL2_image-$SDL_IMAGE_VERSION.tar.gz
cd SDL2_image-$SDL_IMAGE_VERSION
PKG_CONFIG_PATH=$TARGET_DIR/lib/pkgconfig \
CPPFLAGS="-I$TARGET_DIR/include" \
LDFLAGS="-L$TARGET_DIR/lib" \
./configure \
    --host=arm-linux-gnueabihf \
    --prefix=$TARGET_DIR \
    --disable-webp \
    --disable-tif
make -j$JOBS
make install
cd ..

########################################
# 7. Build SDL2_ttf
########################################
fetch_and_extract https://github.com/libsdl-org/SDL_ttf/releases/download/release-$SDL_TTF_VERSION/SDL2_ttf-$SDL_TTF_VERSION.tar.gz
cd SDL2_ttf-$SDL_TTF_VERSION
PKG_CONFIG_PATH=$TARGET_DIR/lib/pkgconfig \
CPPFLAGS="-I$TARGET_DIR/include" \
LDFLAGS="-L$TARGET_DIR/lib" \
./configure \
    --host=arm-linux-gnueabihf \
    --prefix=$TARGET_DIR
make -j$JOBS
make install
cd ..

########################################
# 8. Copy .so files from build/.libs if needed
########################################
for libdir in SDL2-$SDL_VERSION SDL2_image-$SDL_IMAGE_VERSION SDL2_ttf-$SDL_TTF_VERSION; do
    if [ -d $libdir/build/.libs ]; then
        cp -av $libdir/build/.libs/lib*.so* $TARGET_DIR/lib/ || true
    fi
done

########################################
# 9. Verify output
########################################
echo "Build complete! Libraries in $TARGET_DIR/lib:"
ls -l $TARGET_DIR/lib
