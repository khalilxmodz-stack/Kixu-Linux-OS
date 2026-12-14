# HolyC development on Kixu

Kixu includes HolyC editor integration:

- Vim recognizes `.hc` files as the `holyc` file type and enables syntax highlighting.
- The example is installed at `/usr/share/kixu/examples/hello.hc`.
- Terminal Studio can create a HolyC starter project.
- `kixu-holyc source.hc` compiles with `hclang`; add `--run` to execute the output. Use `-o output` to choose its name.

## Compiler availability

The Alpha ISO includes editor support and a compiler launcher, not a bundled HolyC compiler. The referenced Linux compiler, [Ma11ock/hclang](https://github.com/Ma11ock/holyc), is an ahead-of-time LLVM frontend whose upstream build instructions require LLVM 14 or newer. The SliTaz cooking package index currently exposes LLVM 3.2, which does not meet that requirement.

TempleOS's native HolyC compiler/runtime is not a drop-in Linux compiler. A real Kixu compiler package requires a compatible LLVM toolchain and a tested Linux executable output. Until that port exists, `kixu-holyc` reports the missing compiler rather than pretending to compile.

When a compatible hclang build is installed, put it on `PATH` as `hclang`, or set `HCLANG=/absolute/path/to/hclang`.
