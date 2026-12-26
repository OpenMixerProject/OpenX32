# OpenX32

Operating system for the Behringer X32 and Midas M32: bootloader, Linux, root filesystem, FPGA logic and tools, packed into one file that boots from USB. The user interface lives in OpenMixerControl, the DSP code in OpenAudioDSP. `fpga/` is the FPGA code of the current releases, OpenAudioFPGA is its modular successor.

## How we build together

These principles are the same in OpenMixerControl, OpenAudioDSP, OpenAudioFPGA and OpenX32.

We build mixing consoles as a hobby: to have fun, make something cool and understand how it works. AI takes the typing off our hands. People choose what gets built and can explain how it works.

- Before a larger change (a new design, many files, or a choice with real alternatives), describe goal, approach and affected files in a few sentences and get an OK from the person you work for. Start small fixes directly.
- Build on what is there. Change existing functions in place and keep names, order and comments that are still true, so that the diff shows only what is new. Rewriting working code is a decision of its own.
- One topic per commit and per pull request. Separate refactoring, new behaviour and design. Split a change that nobody can review in one sitting into steps that build and work on their own.
- Look for existing work first: open pull requests, recent branches and the [Ticketsystem](https://github.com/OpenMixerProject/Ticketsystem/issues). Offer to continue it instead of building it twice.
- Change behaviour that users notice only when it was asked for, and name it in the summary.
- State the purpose of a change in one or two plain sentences in the commit message, with the ticket URL if there is one. Say when AI wrote a substantial part.
- Explain tables, magic numbers and hardware behaviour in a short comment. Describe what the code does and why, not what was avoided or how the change came about.
- Before you finish, read the whole diff as a reviewer: remove helpers with one caller, unused members, cases that cannot happen and leftovers of earlier attempts.
- Tell the person you work for how the difficult parts work and what was not tested, for example "not tested on hardware".
- Give notes for issues, pull requests and review replies, and let people write that text themselves. We do not post unedited AI text.

## Architecture

- `linux`, `u-boot` and most folders in `software/` are submodules. Leave them unchanged: `compile.sh` copies the patched files and configurations from `files/` into them. Change the copy in `files/`.
- Scripts in `initramfs_root` run on the console with busybox `sh`. Use only what busybox offers.
- A mistake in bootloader, kernel, device tree or init script can keep the console from booting. Name this risk, and how to get back, in the summary.
- The top levels of the FPGA are schematics: `fpga/lattice/QuartusPrime/main_lattice.bdf` and `fpga/xilinx/main.sch`. `main_lattice.vhd` is exported from the `.bdf` and then corrected as described in `ManualFixesWhenExportingVHDL.txt`. If you cannot edit the schematic, list what has to be changed there.
- Check a change in `fpga/` for both FPGAs, Lattice ECP5 and Xilinx Spartan-3A. Keep to VHDL-93, because ISE 14.7 builds the Xilinx version.
- Pins, clocks and registers come from measurements on the hardware. Write down where a value comes from, and mark a guess as a guess.

## Build and test

- `./gitinitsubmodules.sh` and `./setup.sh` prepare a Debian system, `./compile.sh` builds everything, `./compile-docker.sh` does the same in Docker. Building needs a lot of time and disk space, so check scripts first with `bash -n`.
- `ghdl -s --std=93c -fsynopsys <file>` finds syntax errors in VHDL without vendor tools. It also reports missing libraries and entities of other files; those messages are no fault of the code.
- `software/tests` has small programs to test single parts of the hardware on the console.
- Name the model and the FPGA you tested with, or write "not tested on hardware".
- `pre-commit run --all-files` formats the code. Setup once per clone: `pipx install pre-commit && pre-commit install`. `files/` and the generated or third party files listed in `.pre-commit-config.yaml` are excluded.
