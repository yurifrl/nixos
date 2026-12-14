# Toolchain behind the Neovim IDE setup for C++ and Python (config lives in
# ~/DotFiles/home/.config/nvim; guide: ~/DotFiles/IDE.md). Installed here, not
# by Mason: Mason's downloads are generic Linux binaries, and the dotfiles'
# lspconfig.lua skips any tool already on PATH.
{ pkgs, ... }:
let
  # nvim-dap-python talks to debugpy's adapter; keep debugpy out of the
  # user's `python` (uv and project venvs own that) by wrapping a dedicated
  # interpreter as one command.
  debugpy-adapter = pkgs.writeShellScriptBin "debugpy-adapter" ''
    exec ${pkgs.python3.withPackages (p: [ p.debugpy ])}/bin/python -m debugpy.adapter "$@"
  '';
in
{
  environment.systemPackages = with pkgs; [
    # C / C++
    clang-tools # clangd (LSP + clang-tidy), clang-format
    lldb # lldb-dap: debugger for nvim-dap
    cmake # also ctest, which neotest-ctest runs
    ninja
    meson # build tool for the non-CMake C++ projects
    neocmakelsp # CMakeLists.txt LSP

    # Python
    basedpyright # type checking, completion, navigation
    ruff # lint, format, import sorting (also its own LSP)
    debugpy-adapter

    # Editor plumbing
    tree-sitter # nvim-treesitter (main branch) compiles parsers with it
    unzip # Mason unpacks its downloads with it
  ];
}
