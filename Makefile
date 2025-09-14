
# Define the assembler and linker to use
AS = as
LD = ld

# Define the names of all assembly source files (.s)
# The `wildcard` function finds all files matching the pattern.
SOURCES = $(wildcard src/*.s)

# Automatically generate the names of the object files (.o) from the source files.
# The `patsubst` function replaces the `.s` extension with `.o`.
OBJECTS = $(patsubst src/%.s, obj/%.o, $(SOURCES))

# Define the output executable name
TARGETS = $(patsubst src/%.s, bin/%, $(SOURCES))

 # The default target. Running `make` will build the executable.
.PHONY: all
all: $(TARGETS)

# Build each src/*.s into obj/*.o respectively
$(OBJECTS): obj/%.o: src/%.s
	$(AS) --gstabs --32 -o $@ $<

# Link each obj/*.o into bin/* respectively
$(TARGETS): bin/%: obj/%.o
	$(LD) -m elf_i386 -o $@ $< 

# # A phony target to clean up generated files.
# # Phony targets don't represent actual files and prevent conflicts.
.PHONY: clean
clean:
	echo "Cleaning up..."
	rm -f $(TARGETS) $(OBJECTS)
	echo "Clean complete."
