docker build -t sdl2-ssd202d .
LINUX: 
	docker run --rm -v $(pwd)/output:/output sdl2-ssd202d ./build.sh

WINDOWS: 
# In Git Bash 
	# dos2unix build.sh
	# chmod +x build.sh
	docker run --rm -v ${PWD}:/build -w /build sdl2-ssd202d ./build.sh
	docker run --rm -v "F:\gitrepos\sdl2-ssd202d\output:/output" -v "F:\gitrepos\sdl2-ssd202d:/build" -w /build sdl2-ssd202d ./build.sh

# On Device
export SDL_VIDEODRIVER=fbcon
export SDL_AUDIODRIVER=dummy