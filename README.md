# Malnix

A declarative malware analysis environment powered by Nix and Home Manager.

## Included tools

- Ghidra 12.2 (Nixpkgs, with PyGhidra / CPython)
- [JavelinXIX/flare-emu](https://github.com/JavelinXIX/flare-emu) (Unicorn, PyGhidra backend)
- [GhidraLib](https://github.com/msm-code/ghidralib) (existing Nixpkgs extension)
- [Mandiant capa explorer](https://github.com/mandiant/capa/tree/master/capa/ghidra/plugin) and version-matched rules
- [pinksawtooth/ghidra_scripts](https://github.com/pinksawtooth/ghidra_scripts), including FindCrypt, FLIRT support, structure typing and the bundled API hash database

Standalone tools (Sogen and Sogen debugger are experimental and opt-in):

| Tool | Package output | Source |
| --- | --- | --- |
| Detect It Easy | detect-it-easy | Nixpkgs |
| PE-bear | pe-bear | Nixpkgs |
| capa | capa | Nixpkgs |
| FakeNet-NG | fakenet-ng | Mandiant 3.5 (Linux source, NetfilterQueue) |
| FLOSS | floss | Nixpkgs (flare-floss) |
| uv / uvx | uv | Nixpkgs (project Python environments) |
| YARA | yara | Nixpkgs |
| Sogen analyzer | sogen | Upstream pinned source distribution, headless build |
| Sogen debugger (GUI + JSONL CLI) | sogen-dbg | [JavelinXIX/sogen-dbg](https://github.com/JavelinXIX/sogen-dbg), pinned source |
| Hayabusa | hayabusa | Yamato Security's pinned Linux MUSL release (not the unrelated Nixpkgs package) |

**Only pinksawtooth's FindCrypt is included.** The separate Nixpkgs FindCrypt extension is intentionally not installed.

The initial supported platform is x86_64-linux. Malnix manages tools, not a security boundary; run untrusted binaries only in an appropriately isolated analysis VM.

## Install with Home Manager

Add the input and import the supplied module in your Home Manager flake:

~~~nix
inputs.malnix.url = "github:JavelinXIX/malnix";
~~~

In the modules list of your existing Home Manager configuration:

~~~nix
{
  imports = [ inputs.malnix.homeManagerModules.default ];
  programs.malnix.enable = true;
}
~~~

Ensure the module has access to the flake inputs (for example, via extraSpecialArgs). The module uses Malnix's pinned Nixpkgs rather than requiring the host to use an identical revision. Remove any separately installed Ghidra package from home.packages to avoid conflicting launchers. The established components default to enabled. The experimental Sogen CLI and debugger are opt-in; customize the selection as follows:

~~~nix
programs.malnix = {
  enable = true;
  ghidra = {
    enable = true;
    ghidralib.enable = true;
    flare-emu.enable = true;
    capa-explorer.enable = true;
    pinksawtooth-scripts.enable = true;
  };
  tools = {
    detect-it-easy.enable = true;
    pe-bear.enable = true;
    capa.enable = true;
    fakenet-ng.enable = true;
    floss.enable = true;
    uv.enable = true;
    yara.enable = true;
    hayabusa.enable = true;
    sogen.enable = true;
    sogen-dbg.enable = true;
  };
};
~~~

The GitHub repository is currently private; authenticate to access it and any private source inputs. A local checkout is also supported with a path flake input.

After applying Home Manager, run ghidra or use its desktop launcher. Malnix starts the GUI through PyGhidra so the scripts access the shared Python environment. Use Window > Script Manager for findcrypt.py, ApplyFlirtSignatures.java, shellcode_hash_search.py, capa_explorer.py, and other scripts. capa explorer uses its packaged matching rules automatically (override MALNIX_CAPA_RULES to use your own). No separate FindCrypt plugin or manual pip installation is required.

The following are also available:

- malnix-pyghidra: the PyGhidra CLI for script execution and headless analysis
- malnix-python: Python with Ghidra, PyGhidra and the selected Python packages configured
- ghidra-analyzeHeadless: Ghidra's standard Java headless launcher

flare-emu is a library, not a Ghidra toolbar plugin. Import it from a PyGhidra script. The Ghidra backend needs an active Ghidra script context.

## Standalone usage

After Home Manager activation, use die / diec, PE-bear, capa, floss, yara / yarac, and hayabusa as usual. Each tool is also available as a separate flake package, e.g. `nix run .#capa -- --version`. Hayabusa includes the release's rules and configuration next to the binary. The Nix store is immutable: update detection rules by upgrading the package, not by running update-rules against the packaged rule directory. Use your own writable rule directory for custom rules.

## Python analysis projects

`uv` and `uvx` are enabled by default. Malnix's packaged tools and Ghidra's Python environment remain managed by Nix; use uv for separate analysis projects and their lockfiles.

Use a Nix-provided Python interpreter (enter a shell with `nix shell nixpkgs#python3` if your existing environment has none). For example:

~~~sh
uv init
uv venv --python python3 --no-python-downloads
uv add pefile
uv run --locked python -c 'import pefile'
~~~

Commit `pyproject.toml` and `uv.lock`, not the virtual environment. On NixOS, some third-party binary wheels require additional native libraries in a Nix development shell; no global loader or system Python settings are changed by Malnix. For Ghidra-specific scripts, continue to use `malnix-python` or PyGhidra.

## FakeNet-NG

`fakenet` (also `fakenet-ng`) is Mandiant FakeNet-NG 3.5, packaged for Linux with NetfilterQueue, iptables and the upstream listeners/configuration. It is installed by default, but no service, firewall rule or privilege escalation is enabled automatically.

Check the CLI using `fakenet --help` or `nix run .#fakenet-ng -- --help`. For packet diversion, use a dedicated isolated analysis VM and an explicit configuration/mode appropriate to its network. Running the diverter normally requires root or the applicable network capabilities and may alter iptables rules (the upstream default also flushes rules); do not run it on a regular workstation or an exposed network. Linux supports fewer modes/features than Windows. Generated TLS certificates are written to a unique writable temporary directory; do not edit the packaged defaults in the Nix store. Use a separate writable config with `-c` for customization.

## Sogen

`sogen` / `sogen-analyzer` are the [upstream standalone analyzer CLI](https://github.com/momo5502/sogen). The headless build uses Unicorn; optional Rust, SDL and symbol support are disabled. Enable it with `programs.malnix.tools.sogen.enable = true;` or run `nix run .#sogen -- --help`.

Sogen requires a separately prepared guest emulation root; Windows system DLLs are not packaged. See the upstream documentation and use an isolated VM.

## Sogen debugger

Enable `programs.malnix.tools.sogen-dbg.enable = true;` to install both the Qt desktop app (`sogen-dbg`) and headless JSONL interface (`sogen-dbg-cli`). It uses Malnix's pinned native analyzer automatically, even if the standalone Sogen CLI option is off. The debugger's own source is pinned as a normal non-flake input. While the source repository is private, Nix needs authenticated read access; normal unauthenticated GitHub fetching will work once it is public.

~~~sh
sogen-dbg
sogen-dbg-cli --describe
# Or run without activating Home Manager:
nix run .#sogen-dbg
~~~

The application supports x86 and x64 Windows user-mode debugging (host: x86_64 Linux). A separately prepared, disposable Sogen emulation root is still required; Windows DLLs are not bundled. Work in an isolated VM. You can choose a different analyzer explicitly in the GUI or with the CLI's `--analyzer` option.

The package runs upstream offscreen Qt and simulated RSP tests, and a separate Nix check validates the installed GUI/CLI launchers, desktop entry and JSONL schema. Real x86/x64 emulation against Malnix's pinned engine requires additional live testing with a benign test PE and a prepared guest root.

## Build / verification

From a local checkout with Nix and flakes enabled:

~~~sh
nix build .#ghidra
nix flake check
nix run .#ghidra
~~~

Other package outputs include flare-emu, pinksawtooth-scripts, capa-explorer, and each standalone tool. A standalone integration check validates CLI execution, the Hayabusa profile command, FakeNet-NG CLI, uv offline virtual environment creation and a benign YARA rule match. FakeNet-NG's package also checks default configuration loading, Linux imports and TLS certificate generation without modifying host networking. The integration check verifies the assembled modules, Python imports, matching capa rules and hash database, and headless Ghidra JVM startup. GUI behavior and individual script behavior should additionally be checked manually with a benign test binary.

Separate experimental Sogen checks build the native analyzer and debugger, run the debugger's upstream unit tests, and smoke-test the installed entry points.

The source inputs are pinned to exact Git revisions in flake.nix and content hashes in flake.lock. Update dependencies intentionally, running the integration check before accepting an upgrade.

## Status

GitHub Actions verifies Flake evaluation, Home Manager module evaluation, builds the bundle and executes the headless integration check. The first [integration run](https://github.com/JavelinXIX/malnix/actions/runs/51798598286) passed. GUI smoke testing and individual script functionality still require manual verification.
