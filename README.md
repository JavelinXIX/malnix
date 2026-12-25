# Malnix

A declarative malware analysis environment powered by Nix and Home Manager.

## Included tools

- Ghidra 12.2 (Nixpkgs, with PyGhidra / CPython)
- [JavelinXIX/flare-emu](https://github.com/JavelinXIX/flare-emu) (Unicorn, PyGhidra backend)
- [GhidraLib](https://github.com/msm-code/ghidralib) (existing Nixpkgs extension)
- [Mandiant capa explorer](https://github.com/mandiant/capa/tree/master/capa/ghidra/plugin) and version-matched rules
- [pinksawtooth/ghidra_scripts](https://github.com/pinksawtooth/ghidra_scripts), including FindCrypt, FLIRT support, structure typing and the bundled API hash database

Standalone tools (Sogen components are experimental and opt-in):

| Tool | Package output | Source |
| --- | --- | --- |
| Detect It Easy | detect-it-easy | Nixpkgs |
| PE-bear | pe-bear | Nixpkgs |
| capa | capa | Nixpkgs |
| FLOSS | floss | Nixpkgs (flare-floss) |
| YARA | yara | Nixpkgs |
| Sogen analyzer | sogen | Upstream pinned source distribution, headless build |
| Sogen Python runtime | sogen-python | Upstream CPython 3.10 wheel and PyGhidra |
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

Ensure the module has access to the flake inputs (for example, via extraSpecialArgs). The module uses Malnix's pinned Nixpkgs rather than requiring the host to use an identical revision. Remove any separately installed Ghidra package from home.packages to avoid conflicting launchers. The established components default to enabled. The experimental Sogen components are opt-in pending CI validation; customize the selection as follows:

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
    floss.enable = true;
    yara.enable = true;
    hayabusa.enable = true;
    sogen.enable = true;
    sogen-python.enable = true;
  };
};
~~~

The GitHub repository is currently private; authenticate to access it. A local checkout is also supported with a path flake input.

After applying Home Manager, run ghidra or use its desktop launcher. Malnix starts the GUI through PyGhidra so the scripts access the shared Python environment. Use Window > Script Manager for findcrypt.py, ApplyFlirtSignatures.java, shellcode_hash_search.py, capa_explorer.py, and other scripts. capa explorer uses its packaged matching rules automatically (override MALNIX_CAPA_RULES to use your own). No separate FindCrypt plugin or manual pip installation is required.

The following are also available:

- malnix-pyghidra: the PyGhidra CLI for script execution and headless analysis
- malnix-python: Python with Ghidra, PyGhidra and the selected Python packages configured
- ghidra-analyzeHeadless: Ghidra's standard Java headless launcher

flare-emu is a library, not a Ghidra toolbar plugin. Import it from a PyGhidra script. The Ghidra backend needs an active Ghidra script context.

## Standalone usage

After Home Manager activation, use die / diec, PE-bear, capa, floss, yara / yarac, and hayabusa as usual. Each tool is also available as a separate flake package, e.g. `nix run .#capa -- --version`. Hayabusa includes the release's rules and configuration next to the binary. The Nix store is immutable: update detection rules by upgrading the package, not by running update-rules against the packaged rule directory. Use your own writable rule directory for custom rules.

## Sogen and sogen-emu

`sogen` / `sogen-analyzer` are the upstream standalone analyzer CLI. The headless build uses Unicorn; optional Rust, SDL and symbol support are disabled. `malnix-sogen-python` and `malnix-sogen-pyghidra` are a separate CPython 3.10 environment, with the upstream Sogen wheel, JPype 1.5.2 and PyGhidra 3.2.0. This avoids replacing the primary Ghidra Python environment. Python 3.10 is end-of-life, so use this legacy environment only in an isolated analysis VM.

To include the private JavelinXIX/sogen-emu library, add the pinned source to your own flake (authenticate to GitHub over SSH):

~~~nix
inputs.sogen-emu-src = {
  url = "git+ssh://git@github.com/JavelinXIX/sogen-emu?rev=e6a4424800ed3161955c2403ba06d16f6cb8467d";
  flake = false;
};
~~~

Then configure the Home Manager module:

~~~nix
programs.malnix.tools.sogen-emu = {
  enable = true;
  source = inputs.sogen-emu-src.outPath;
};
~~~

The same `malnix-sogen-python` command then also provides `import sogen_emu`. Private source is optional so that users without access can build the public packages. Sogen requires a separately prepared guest emulation root; Windows system DLLs are not packaged. See the upstream documentation and use an isolated VM.

## Build / verification

From a local checkout with Nix and flakes enabled:

~~~sh
nix build .#ghidra
nix flake check
nix run .#ghidra
~~~

Other package outputs include flare-emu, pinksawtooth-scripts, capa-explorer, and each standalone tool. A standalone integration check validates CLI execution, the Hayabusa profile command and a benign YARA rule match. The integration check verifies the assembled modules, Python imports, matching capa rules and hash database, and headless Ghidra JVM startup. GUI behavior and individual script behavior should additionally be checked manually with a benign test binary.

Separate experimental Sogen integration checks build the CLI, check its help output and exercise the Python/JVM runtime. The private helper's unit tests run at package build time when its source is supplied. The default CI does not fetch private source. To test the helper in Actions, define a read-only repository secret named `SOGEN_EMU_READ_TOKEN` scoped to the helper repository and manually dispatch Nix CI.

The source inputs are pinned to exact Git revisions in flake.nix and content hashes in flake.lock. Update dependencies intentionally, running the integration check before accepting an upgrade.

## Status

GitHub Actions verifies Flake evaluation, Home Manager module evaluation, builds the bundle and executes the headless integration check. The first [integration run](https://github.com/JavelinXIX/malnix/actions/runs/51798598286) passed. GUI smoke testing and individual script functionality still require manual verification.
