# HolyC development on Kixu

Kixu includes a real Linux HolyC compiler, not only Vim syntax highlighting.

- Compiler: **HCC** from [Jamesbarford/holyc-lang](https://github.com/Jamesbarford/holyc-lang), pinned to v0.0.17-beta.
- Compiler command: `hcc`.
- Native compiler target: x86_64 Linux.
- Kixu packages the static HCC executable, `tos.HH`, and `libtos.a`.
- The Kixu launcher uses ahead-of-time (AOT) compilation by default. The HCC JIT backend is also built because upstream's AOT object writer shares those backend interfaces; advanced HCC JIT/REPL options are available but are not the default workflow.
- TempleOS-specific graphics, filesystem and kernel APIs are not provided by this Linux compiler.

## Quick start

Create a file named `hello.hc`:

```c
U0 Main()
{
    "Hello from HolyC on Kixu!\n";
}
Main;
```

Compile it to a native Linux executable:

```sh
hcc hello.hc -o hello
./hello
```

Or use the Kixu helper to compile and immediately run it:

```sh
kixu-holyc --run hello.hc
```

To build without running:

```sh
kixu-holyc -o hello hello.hc
./hello
```

The Terminal Studio HolyC project template creates `main.hc`. Its **Build a project** action compiles it to `app`, and **Run a project** compiles and runs it.

## Compiler notes

HCC is an actively developed, beta-quality compiler. Its upstream README warns that some compiler errors and language features may be imperfect. It supports many HolyC features and generates Linux AOT executables, but it is not the TempleOS compiler/runtime and does not make TempleOS-only APIs available.

## How Kixu builds HCC

The build script checks out a pinned upstream commit, builds HCC as a static executable, builds the HolyC standard library archive, compiles and runs Kixu's sample, and runs the upstream AOT test suite. The generated files are staged under `.build-workspace/holyc-stage` and added to the ISO by `scripts/build-iso.sh`.

Manual build-host dependencies:

- Git
- GCC and the C toolchain
- CMake and Make
- binutils (including `readelf`)

Run:

```sh
sh scripts/build-holyc.sh
sh tests/test-holyc.sh
```
