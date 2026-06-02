.PHONY: build run install clean

BINARY = traffic-light
SOURCES = Sources/TrafficLight.swift

build:
	swiftc -o $(BINARY) $(SOURCES) -framework Cocoa -framework Foundation
	@echo "✅ Build complete: ./$(BINARY)"

run: build
	./$(BINARY) &

install: build
	@mkdir -p ~/.claude/traffic-light
	cp $(BINARY) ~/.claude/traffic-light/$(BINARY)
	cp scripts/ctl ~/.claude/traffic-light/ctl
	cp scripts/hook.py ~/.claude/traffic-light/hook.py
	chmod +x ~/.claude/traffic-light/ctl
	@echo "✅ Installed to ~/.claude/traffic-light/"

clean:
	rm -f $(BINARY)
	@echo "✅ Cleaned"
