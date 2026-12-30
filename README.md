<h1 align="center"><img src="assets/logo.png" width="320" alt="Malnix — Inspect. Dissect. Understand."></h1>

<p align="center">A reproducible malware analysis toolkit for Linux, powered by Nix.</p>

## Quick start (Linux, no Home Manager required)

Install [Nix](https://nixos.org/download/) with `nix-command` and `flakes`
enabled. **NixOS is optional.** The supported packaging target is
`x86_64-linux`; Ubuntu is used in CI. Other Linux distributions can use the
same Nix flake, independently of their native package manager.

| Profile | Contents |
| --- | --- |
| `default` / `full` | All established malware analysis tools, desktop launchers and artwork, excluding experimental Sogen |
| `cli` | Command-line analysis tools for servers, automation and isolated jobs, including headless Ghidra/PyGhidra and diec (their upstream closures still include GUI libraries) |

~~~sh
# Install the full toolkit into your Nix profile.
nix profile install github:JavelinXIX/malnix
# OR install only the command-line toolkit.
nix profile install github:JavelinXIX/malnix#cli

# Try it temporarily without installing into your profile.
nix shell github:JavelinXIX/malnix#cli
nix shell github:JavelinXIX/malnix#full

# Use an individual command without installing a bundle.
nix run github:JavelinXIX/malnix#hayabusa -- list-profiles
~~~

Select one profile; installing both in the same Nix profile may cause
duplicate executable collisions. Individual packages remain available as
flake outputs. The full profile provides desktop files, icons, and wallpaper
at `share/malnix/wallpaper.png` within the profile; it does not change
your wallpaper or start services. GUI apps need an existing desktop session
and working graphics drivers; some non-NixOS GPU configurations may need
additional host-specific setup (such as nixGL).

WSL2 and Nix-enabled Linux containers can use the CLI profile, but kernel,
FUSE, networking and GUI features depend on the host. Native Windows,
macOS and ARM are not supported by these profiles. Container images are
not published; use the CLI profile inside an existing Nix-enabled container.

For existing users, `#ghidra` still installs only Ghidra and `nix run github:JavelinXIX/malnix` still launches it. The default **installed package** is now the full toolkit. Sogen remains an explicit opt-in via `#sogen`.

## Optional NixOS system-wide integration

An existing NixOS flake can import the module (Home Manager is not required):

~~~nix
# Add to your flake inputs:
inputs.malnix.url = "github:JavelinXIX/malnix";

# In a NixOS module with access to inputs:
{
  imports = [ inputs.malnix.nixosModules.default ];
  programs.malnix = {
    enable = true;
    profile = "full"; # or "cli"
  };
}
~~~

The NixOS module installs only packages system-wide; it does not configure
privileged services or an analysis VM. To use per-tool toggles and automatic
wallpaper configuration, use the Home Manager module instead. Do not enable
both for the same user unless intentionally managing duplicate packages.

## Included tools

- Ghidra 12.2 (Nixpkgs, with PyGhidra / CPython)
- [JavelinXIX/flare-emu](https://github.com/JavelinXIX/flare-emu) (Unicorn, PyGhidra backend)
- [GhidraLib](https://github.com/msm-code/ghidralib) (existing Nixpkgs extension)
- [Mandiant capa explorer](https://github.com/mandiant/capa/tree/master/capa/ghidra/plugin) and version-matched rules
- [pinksawtooth/ghidra_scripts](https://github.com/pinksawtooth/ghidra_scripts), including FindCrypt, FLIRT support, structure typing and the bundled API hash database

Standalone tools (Sogen is experimental and opt-in):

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

Ensure the module has access to the flake inputs (for example, via extraSpecialArgs). The module uses Malnix's pinned Nixpkgs rather than requiring the host to use an identical revision. Remove any separately installed Ghidra package from home.packages to avoid conflicting launchers. The established components default to enabled. The experimental Sogen CLI is opt-in pending CI validation; customize the selection as follows:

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
  };
};
~~~

A local checkout is also supported with a path flake input.

After applying Home Manager, run ghidra or use its desktop launcher. Malnix starts the GUI through PyGhidra so the scripts access the shared Python environment. Use Window > Script Manager for findcrypt.py, ApplyFlirtSignatures.java, shellcode_hash_search.py, capa_explorer.py, and other scripts. capa explorer uses its packaged matching rules automatically (override MALNIX_CAPA_RULES to use your own). No separate FindCrypt plugin or manual pip installation is required.

The following are also available:

- malnix-pyghidra: the PyGhidra CLI for script execution and headless analysis
- malnix-python: Python with Ghidra, PyGhidra and the selected Python packages configured
- ghidra-analyzeHeadless: Ghidra's standard Java headless launcher

flare-emu is a library, not a Ghidra toolbar plugin. Import it from a PyGhidra script. The Ghidra backend needs an active Ghidra script context.

## Wallpaper

[![Malnix desktop wallpaper](assets/wallpaper.png)](assets/wallpaper.png)

The official Malnix wallpaper (1672 × 941, approximately 16:9) is installed at `$XDG_DATA_HOME/malnix/wallpaper.png` (normally `~/.local/share/malnix/wallpaper.png`). In Xfce it is applied at each login to configured monitor/workspace backgrounds, with zoomed scaling. Other desktop environments can select the image manually.

To keep the image installed but manage your own Xfce background, set:

~~~nix
programs.malnix.wallpaper.xfce.enable = false;
~~~

To skip installing and applying the wallpaper entirely, set `programs.malnix.wallpaper.enable = false;`. Disabling automatic application does not restore the previous wallpaper.

## Standalone usage

After profile installation or Home Manager activation, use die / diec, PE-bear, capa, floss, yara / yarac, and hayabusa as usual. Each tool is also available as a separate flake package, e.g. `nix run .#capa -- --version`. Hayabusa includes the release's rules and configuration next to the binary. The Nix store is immutable: update detection rules by upgrading the package, not by running update-rules against the packaged rule directory. Use your own writable rule directory for custom rules.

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

## Build / verification

From a local checkout with Nix and flakes enabled:

~~~sh
nix build .#ghidra
nix build .#cli .#full
nix flake check
nix run .#ghidra
~~~

Other package outputs include flare-emu, pinksawtooth-scripts, capa-explorer, and each standalone tool. A standalone integration check validates CLI execution, the Hayabusa profile command, FakeNet-NG CLI, uv offline virtual environment creation and a benign YARA rule match. FakeNet-NG's package also checks default configuration loading, Linux imports and TLS certificate generation without modifying host networking. The integration check verifies the assembled modules, Python imports, matching capa rules and hash database, and headless Ghidra JVM startup. GUI behavior and individual script behavior should additionally be checked manually with a benign test binary.

A separate experimental Sogen integration check builds the CLI and checks its help output.

The source inputs are pinned to exact Git revisions in flake.nix and content hashes in flake.lock. Update dependencies intentionally, running the integration check before accepting an upgrade.

## Status

GitHub Actions on Ubuntu verifies flake evaluation, both optional modules, the CLI/full bundles and profile installation, and executes the headless integration checks. The first [integration run](https://github.com/JavelinXIX/malnix/actions/runs/51798598286) passed. GUI smoke testing and individual script functionality still require manual verification.
