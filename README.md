# Malnix

A declarative malware analysis environment powered by Nix and Home Manager.

## Initial scope (v0.1)

- Ghidra 12.2 (Nixpkgs, with PyGhidra / CPython)
- [JavelinXIX/flare-emu](https://github.com/JavelinXIX/flare-emu) (Unicorn, PyGhidra backend)
- [GhidraLib](https://github.com/msm-code/ghidralib) (existing Nixpkgs extension)
- [Mandiant capa explorer](https://github.com/mandiant/capa/tree/master/capa/ghidra/plugin) and version-matched rules
- [pinksawtooth/ghidra_scripts](https://github.com/pinksawtooth/ghidra_scripts), including FindCrypt, FLIRT support, structure typing and the bundled API hash database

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

Ensure the module has access to the flake inputs (for example, via extraSpecialArgs). The module uses Malnix's pinned Nixpkgs rather than requiring the host to use an identical revision. Remove any separately installed Ghidra package from home.packages to avoid conflicting launchers. All initial components default to enabled; to disable any of them:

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
};
~~~

The GitHub repository is currently private; authenticate to access it. A local checkout is also supported with a path flake input.

After applying Home Manager, run ghidra or use its desktop launcher. Malnix starts the GUI through PyGhidra so the scripts access the shared Python environment. Use Window > Script Manager for findcrypt.py, ApplyFlirtSignatures.java, shellcode_hash_search.py, capa_explorer.py, and other scripts. capa explorer uses its packaged matching rules automatically (override MALNIX_CAPA_RULES to use your own). No separate FindCrypt plugin or manual pip installation is required.

The following are also available:

- malnix-pyghidra: the PyGhidra CLI for script execution and headless analysis
- malnix-python: Python with Ghidra, PyGhidra and the selected Python packages configured
- ghidra-analyzeHeadless: Ghidra's standard Java headless launcher

flare-emu is a library, not a Ghidra toolbar plugin. Import it from a PyGhidra script. The Ghidra backend needs an active Ghidra script context.

## Build / verification

From a local checkout with Nix and flakes enabled:

~~~sh
nix build .#ghidra
nix flake check
nix run .#ghidra
~~~

Other package outputs are flare-emu, pinksawtooth-scripts and capa-explorer. The integration check verifies the assembled modules, Python imports, matching capa rules and hash database, and headless Ghidra JVM startup. GUI behavior and individual script behavior should additionally be checked manually with a benign test binary.

The source inputs are pinned to exact Git revisions in flake.nix and content hashes in flake.lock. Update dependencies intentionally, running the integration check before accepting an upgrade.

## Status

GitHub Actions verifies Flake evaluation, Home Manager module evaluation, builds the bundle and executes the headless integration check. The first [integration run](https://github.com/JavelinXIX/malnix/actions/runs/51798598286) passed. GUI smoke testing and individual script functionality still require manual verification.
