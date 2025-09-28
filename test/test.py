import os
import mmap
import ctypes
import time
import sdl2
import sdl2.ext
import sdl2.sdlttf as sdlttf

# -----------------------
# Configuration
# -----------------------
WIDTH, HEIGHT = 640, 480
FPS = 30
FB_DEV = "/dev/fb0"
IMAGE_FILE = "test.png"        # PNG file
FONT_FILE = "DejaVuSans.ttf"   # TTF file
FONT_SIZE = 24
TEXT = "Hello SSD202D!"

# -----------------------
# Initialize SDL2 offscreen
# -----------------------
sdl2.SDL_SetHint(b"SDL_VIDEODRIVER", b"dummy")
if sdl2.SDL_Init(sdl2.SDL_INIT_VIDEO) != 0:
    raise RuntimeError(f"SDL_Init failed: {sdl2.SDL_GetError().decode()}")

if sdlttf.TTF_Init() != 0:
    raise RuntimeError(f"TTF_Init failed: {sdlttf.TTF_GetError().decode()}")

# Create offscreen surface
surface_ptr = sdl2.SDL_CreateRGBSurfaceWithFormat(
    0, WIDTH, HEIGHT, 32, sdl2.SDL_PIXELFORMAT_ARGB8888
)
surface = surface_ptr.contents
sdl2.SDL_FillRect(surface_ptr, None, 0xFF000000)  # fill black

# -----------------------
# Load PNG image
# -----------------------
factory = sdl2.ext.SpriteFactory(sdl2.ext.SOFTWARE)
sprite = factory.from_image(IMAGE_FILE)
converted_sprite = sdl2.SDL_ConvertSurfaceFormat(
    sprite.surface, surface.format.contents.format, 0
)
sdl2.SDL_BlitSurface(converted_sprite, None, surface_ptr, None)
sdl2.SDL_FreeSurface(converted_sprite)

# -----------------------
# Render Text
# -----------------------
font = sdlttf.TTF_OpenFont(FONT_FILE.encode(), FONT_SIZE)
if not font:
    raise RuntimeError(f"Failed to load font: {sdlttf.TTF_GetError().decode()}")

text_surface_ptr = sdlttf.TTF_RenderUTF8_Blended(
    font, TEXT.encode(), sdl2.SDL_Color(255, 255, 255, 255)
)
converted_text = sdl2.SDL_ConvertSurfaceFormat(
    text_surface_ptr, surface.format.contents.format, 0
)
sdl2.SDL_BlitSurface(converted_text, None, surface_ptr, None)
sdl2.SDL_FreeSurface(converted_text)
sdl2.SDL_FreeSurface(text_surface_ptr)
sdlttf.TTF_CloseFont(font)

# -----------------------
# Map framebuffer
# -----------------------
fb_fd = os.open(FB_DEV, os.O_RDWR)
fb_mem = mmap.mmap(fb_fd, WIDTH*HEIGHT*4, mmap.MAP_SHARED, mmap.PROT_WRITE | mmap.PROT_READ)

# -----------------------
# Fast framebuffer copy with vertical+horizontal flip
# -----------------------
def blit_surface_to_fb_flipped(surface_ptr, fb_mem, WIDTH, HEIGHT):
    start_time = time.time()
    surface = surface_ptr.contents
    pixels_ptr = ctypes.cast(surface.pixels, ctypes.POINTER(ctypes.c_uint32))
    row_bytes = surface.pitch

    for y in range(HEIGHT):
        src_row = HEIGHT - 1 - y  # vertical flip
        # compute the address of the row in memory
        addr = ctypes.addressof(pixels_ptr.contents) + src_row * row_bytes
        # map row as ctypes array
        row = (ctypes.c_uint32 * WIDTH).from_address(addr)
        # horizontal flip
        flipped_row = (ctypes.c_uint32 * WIDTH)(*reversed(row))
        # copy to framebuffer
        ctypes.memmove(ctypes.addressof(ctypes.c_char.from_buffer(fb_mem, y*row_bytes)),
                       flipped_row, row_bytes)

    elapsed = (time.time() - start_time) * 1000
    print(f"blit_surface_to_fb took {elapsed:.2f} ms")

# -----------------------
# Main loop
# -----------------------
try:
    while True:
        blit_surface_to_fb_flipped(surface_ptr, fb_mem, WIDTH, HEIGHT)
        time.sleep(1 / FPS)
except KeyboardInterrupt:
    pass
finally:
    fb_mem.close()
    os.close(fb_fd)
    sdl2.SDL_FreeSurface(surface_ptr)
    sdlttf.TTF_Quit()
    sdl2.SDL_Quit()
