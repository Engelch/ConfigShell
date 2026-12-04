# Welcome to ConfigShell

<!-- markdownlint-disable MD007 -->

## Contents

<!-- TOC GFM -->

- [Last Upgrade](#last-upgrade)
- [About](#about)
- [Changelog / Release Notes](#changelog--release-notes)
    - [261204 scan, pdf-interleave](#261204-scan-pdf-interleave)
    - [261122 mdWrap, jwt-show.sh, rgf](#261122-mdwrap-jwt-showsh-rgf)
    - [260416](#260416)
    - [260413](#260413)
    - [260403](#260403)
    - [260328](#260328)
    - [260318](#260318)
    - [260312](#260312)
    - [260309](#260309)
    - [260308](#260308)
    - [260307](#260307)
    - [260303](#260303)
    - [260302](#260302)
    - [260220](#260220)
    - [260127](#260127)
    - [250721 k8pod-get k8logs](#250721-k8pod-get-k8logs)
    - [250621 cpkg fix](#250621-cpkg-fix)
    - [250620 els, ela](#250620-els-ela)
    - [250619 fedora-install.sh](#250619-fedora-installsh)
    - [250609 zig Programming Language Support](#250609-zig-programming-language-support)
    - [250609 starhip fix](#250609-starhip-fix)
    - [250523 git-status-all new -u option](#250523-git-status-all-new--u-option)
- [Security Notice](#security-notice)
- [License](#license)
- [Modular, Optional Extensions](#modular-optional-extensions)
- [Benefits of ConfigShell](#benefits-of-configshell)
    - [Daily Use Support](#daily-use-support)
    - [Documentation Support](#documentation-support)
    - [Scanning Support](#scanning-support)
    - [Development Support](#development-support)
    - [ConfigLinux](#configlinux)
    - [ConfigDarwin](#configdarwin)
- [Installation of ConfigShell](#installation-of-configshell)
    - [Original Repository](#original-repository)
    - [Installation to /opt/ConfigShell](#installation-to-optconfigshell)
        - [Case Sensitivity](#case-sensitivity)
    - [Install Shell Integration](#install-shell-integration)
        - [Automatic Upgrade of ConfigShell](#automatic-upgrade-of-configshell)
        - [Verifying Installation](#verifying-installation)
- [Contact](#contact)

<!-- TOC -->

## Last Upgrade

4th December 2026

## About

*ConfigShell* offers you scripts and helper routines that were created over the
last 40 years to support your work with either *bash*, *zsh*, or *fish*.  For
security reasons, ConfigShell neither contains binaries nor encrypted data.
ConfigShell is under the MIT license.

The origins of ConfigShell are from the late 1980's. The first bits were started
still on SunOS, Ultrix, Xenix, and Microport UNIX. Some of you might still
remember...

## Changelog / Release Notes

### 261204 scan, pdf-interleave

- `scan` 1.1.0 new command to scan from any AirScan (eSCL) network scanner,
straight from the shell. No driver, no GUI and no vendor software are needed;
`curl` is enough. Runs on macOS and Linux (Fedora, Debian).
    - `scan -l` lists the scanners found in the network.
    - Flatbed, document feeder (`-a`) and duplex (`-d`); output as PDF, PNG or
    JPEG.
    - Every page is saved as it arrives, and existing files are never
    overwritten.
    - Linux needs `avahi-browse` to find scanners (Debian: `avahi-utils`,
    Fedora: `avahi-tools`).
    - Example: `scan -a contract.pdf` turns the stack in the feeder into one
    PDF.
- `pdf-interleave` 1.0.0 new command to make double-sided documents with a
single-sided feeder: scan the fronts, turn the stack over, scan the backs. The
back sides are put into reading order behind their front sides, and the page
counts are checked. The result is a new file; the two scans stay untouched.
Uses `qpdf`, `pdftk` or poppler if installed, otherwise PDFKit on macOS.
    - Example: `pdf-interleave fronts.pdf backs.pdf document.pdf`
- Both are plain shell scripts under the MIT license.

### 261122 mdWrap, jwt-show.sh, rgf

- `mdWrap` 1.1.0 new command to re-wrap the prose of Markdown files to a
maximum line length (default 80, `-w <n>`). Paragraphs, list items and block
quotes are re-filled; headings, code blocks, tables, HTML, front matter and
math are copied unchanged. Multiple blank lines are reduced to one
(markdownlint MD012). `-i` writes back into the files and leaves files that
are already well formatted untouched. Pure bash, requires GNU getopt.
    - Example: `mdWrap -i README.md`
- `jwt-show.sh` 1.2.0 new script to decode JWTs from files or stdin and show
header and payload via `jq`, plus `iat`, `nbf` and `exp` as readable UTC
timestamps with an `expired` flag (`-r` omits them). A leading `Bearer` is
accepted.
    - `-p <keyfile>` verifies the signature against a public key or X.509
    certificate (PEM or DER) for RS*, PS*, ES* and EdDSA. HS* and unsigned
    tokens are reported as not verified. Claims and the certificate itself
    are not checked.
    - Without `-p` the signature is not verified.
- `rgf` 1.0.0 new command to search file names with ripgrep. `rgf [opts]
<pattern>` runs `rg --files | rg [opts] <pattern>`, so rg options such as
`-i`, `-F` or `-v` work as usual. Hidden and git-ignored files are skipped,
as with `rg --files`.

### 260416

- emergency patch to set umask to 022 (wrong 002)

### 260413

- tls command also output the extended key usage for each certificate

### 260403

- improved vimrc file

### 260328

- fix in iptables. Thanks to Daniel.
- els, ell, ela now all based on eza and using gnu-getopt and offering -t.

### 260318

- error fix fish: loading ~/.cargo/env.fish instead of bourne shell version

### 260312

- git-update-all v1.1.3 fixed a wrong warning

### 260309

- git-status-all v1.1.1 checks for required gnu-getopt on Darwin
- vim shiftwidth fix for YAML files
- rust paths added for system-wide installations
- fixing permissions
- setting default umask to 002 again.

### 260308

- `b` command checks now if `bat` is called `bat` or `batcat` as on Debian
Trixie systems.

### 260307

- `gipu`, `gipua` accept an optional list of remote git repositories as
arguments.

### 260303

- `share/bash.mini.skeleton.sh` changed for short and long options support
- default umask changed to 007 for group work collaboration

### 260302

- `md` new command to format MarkDown files for the terminal using `glow`
- `mdl` is calling markdownlint which will run markdownlint as a container
    - The option `-p` disables pulling of the newest container
- `git-status-all` with new option `-t` for timeouts after 30s
- `dot.vimrc` a lot of clean ups done
- PostgreSQL development support
    - `psql-init.sh` version 1.8 is now compatible with PSQL version 18.
    - `psql-showUsers.sh` lists non localadm users in db-connect.pws
    - `psql-createUsers.sh` creates non localadm users from db-connect.pws
    - `psql-dropUsers.sh` deletes non localadm users from db-connect.pws

### 260220

- `bin/shell/{lladir,llatr,lldir,ell}` tools cleaned up.
- new `bin/lstr` for an `ls -tr to sort files.
- README.md is markdown-linted. Only the TOC is still a challenge.

In review mode to slim ConfigShell. Bugs:

- db-psql-init does not work with PSQL18.
- fish-omf-install again does not work as expected.
- thinking about an easier way to install fonts for fish's bobthefish.

### 260127

- vim supports markdown toc generation. S-F3 allows you to add a TOC which is
updated as soon as the file is written. Support can be installed using
`vim-markdownTocInstall.sh`.
- `asl` to call `ansible-lint`
- `mdl` to call `markdownlint_cli2` executed as a docker or podman container.
This script tries now to always pull for the newest image.
- `container-run.sh` is a utility to abstract from whether docker or podman is
installed. It now also supports the `-v` option to allow further mappings.
- `cr.sh` is an abbreviation for `container-run.sh`
- `git-status-all` provices a hierarchical overview about the status, compared
to the remote tracking one. The option `-u` automatically allows for
upgrades/pulls if the local version is behind the remote one.
- `fish` disables `starship` to be compatible again with `fish-omf-install`
- `cpu` alias `cpkg` also tries to update `flatpak` files, working well for
Fedora.

### 250721 k8pod-get k8logs

- k8pod-get can get an argument now which is used to limit the output of
k8pod-get with `grep -E`
- k8logs supports now the -f options for `tail -f` mode if one pod is specified

### 250621 cpkg fix

Fixed a stupid error to upgrade your OS.  You can easily do it using the `cpu`
script which actually calls `cpkg upgrade`.

### 250620 els, ela

`ela` and `els` are new shell scripts with reasonable defaults for the eza
ls-replacement. The eza is written in Rust and is not installed by ConfigShell.

### 250619 fedora-install.sh

Script to install often used applications to use a Fedora installation for
software development and deployment.

### 250609 zig Programming Language Support

Support for [zig](https://ziglang.org) installation under `/opt/zig`.

### 250609 starhip fix

Starship is a prompt utility for bash, zsh, and fish. If starship is installed
on a host with ConfigShell, then it is used. A timeout issue was existing under
OSX for node JS. This is supposed to be fixed by this patch.

### 250523 git-status-all new -u option

`git-status-all` traverses the current directory tree; you can also specify
directories as arguments. If a directory is a git repository, it shows it
status, in particular versus a potential remote repository. The new option `-u`
tries to pull the latest version the current branch, if the branch is behind the
remote one. This is great to upgrade you working environment.

## Security Notice

**ConfigShell is script-only.**

I.e., it contains only scripts and / or configuration files. There are no
binaries included in the  ConfigShell repository. Furthermore, no encryption is
used. So, you shall be able to see what every bit does.

This is different for the optional git submodules such as ConfigLinux and
ConfigDarwin. ConfigShell can be used without the git submodules.

## License

ConfigShell and also the modules are all under the MIT license.

## Modular, Optional Extensions

![ConfigShell Modules](img/configShell-gitSubmodules.drawio.png)

Overall, all *ConfigShell* elements are under the MIT license. Furthermore, it
splits into multiple parts. These parts are realised using git submodules:

1. The basic *ConfigShell* is appropriate for all UNIX™-like operating systems
2. A special git sub-module for Linux-specifics called *ConfigLinux*
3. A special git sub-module for OSX-specifics called *ConfigDarwin*
4. A git sub-module called *PowerlineFonts*

Again, the basic ConfigShell can be used without the sub-modules. These
sub-modules may also contain binaries.

## Benefits of ConfigShell

### Daily Use Support

*ConfigShell* offers **Daily Use** shell support for the shells:

1. [bash](https://www.gnu.org/software/bash/) [GPLv3
   license](https://www.gnu.org/licenses/gpl-3.0.html)
2. [fish](https://fishshell.com/) [GPLv2
   based](https://fishshell.com/docs/current/license.html)
3. [zsh](https://zsh.org) [MIT license, parts with
   GPL](https://github.com/zsh-users/zsh/blob/master/LICENCE)

### Documentation Support

### Scanning Support

Put the paper into the scanner and type one command. `scan` talks to AirScan
(eSCL) network scanners directly, so there is no driver and no scanner
application to install, and it behaves the same on macOS and Linux.
`pdf-interleave` turns two single-sided passes through the feeder into one
correctly ordered, double-sided PDF.

### Development Support

1. Documentation and version control support
   1. LaTeX, Markdown, and Marp scripts. You can check the
      `/opt/ConfigShell/doc` directory. It contains one Markdown file. It is
      formatted using classical Markdown and LaTeX. Please, watch the
      difference. Both PDF files are created using a Makefile.

      If you want to try, just change the `README.md` a bit and say make (with
              ConfigShell: it is just an `m`) in the `/opt/ConfigShell/doc`
      directory. Afterwards, the reset everything just say:

      ```bash  
      cd /opt/ConfigShell  # make sure that you are in ConfigShell
      git reset --hard
      ```

   2. git abbreviations
2. Development-specific support
   1. Utilities for go programming
   2. Script for creating container images and EKS (AWS K8s) support
   3. [Kubernetes (K8s) utilities](./doc/k8s-helpers.md)
   4. git utilities such as [git gee](./doc/git-gee.md) and overall versioning
      support (based on bumpversion)
3. Connectivity and generic shell scripts
   1. tmux scripts
   2. route53 (AWS DNS) utility
   3. Additional helper routines like `eir`, `rmbak`, `8601`, `ll`, `lla`,
      `llad`, and many others

Individual documents exist to introduce these enhancements. Please feel free to
comment and to suggest improvements.

### ConfigLinux

The ConfigLinux sub-module is to be installed as `/opt/ConfigShell/ConfigLinux`.
It contains enhancements like:

1. Binaries
   1. signfile
   2. fast SHA256 calculator
2. Terminal support
   1. gnome-terminal configurations
   2. icons for JetBrains applications for Linux X11/Wayland environments.

### ConfigDarwin

The ConfigDarwin sub-module is to be installed as
`/opt/ConfigShell/ConfigDarwin`. It contains enhancements like:

1. Binaries
   1. signfile
   2. fast SHA256 calculator
2. Terminal support
   1. Mac Terminal Profiles
   2. iTerm profiles
3. Keyboard Maestro macro files for Unicode support to allow for typing Nordic
   or German letters and math-symbols like:
   1. `\->` becomes to →, and many more like this including `\leadsto`
   2. `\ae` becomes to ä
   3. `\"a` also becomes to an ä
   4. `\(c)` becomes to a ©
   5. ...

## Installation of ConfigShell

### Original Repository

The original ConfigShell can be found at
[github](https://github.com/engelch/ConfigShell).

### Installation to /opt/ConfigShell

First check, if you can create a directory `/opt/ConfigShell`. You can do this
by executing:

```bash
mkdir /opt/ConfigShell
```

If this fails because of permissions, either speak with your system
administrator for help or if you also have this role, do:

```bash
sudo mkdir /opt/ConfigShell
sudo chown <<yourUserName>> /opt/ConfigShell
```

Now, you should be able to install ConfigShell using the command:

```bash
git clone https://github.com/engelch/ConfigShell /opt/ConfigShell
```

#### Case Sensitivity

ConfigShell requires that it is installed as `/opt/ConfigShell`. Of course, this
file can also be a symbolic link (s-link) to another directory.

The combination of upper- and lower-case characters is important. A more generic
version existed before but as it increased the complexity of many scripts, this
flexibility was removed.

### Install Shell Integration

To install the shell integration just execute:

```bash
/opt/ConfigShell/installDotFiles2home
```

This command is understood to be idempotent, i.e. you can run it multiple times.

#### Automatic Upgrade of ConfigShell

We installed ConfigShell on many hosts. But, how to keep it up-to-date? Luckily,
   ConfigShell helps you with that. Just run the commands:

```bash
cd
[ ! -d .bashrc.d ] && mkdir .bashrc.d
cd .bashrc.d
ln -sf /opt/ConfigShell/bin/upgradeConfigShell.sh .
```

`~/.bashrc.d/*.sh` are executed by fish AND bash. They are run in a sub-shell.
              Note: `~/.bashrc.d/*.rc` are sourced by bash only. This approach
              was chosen to avoid duplication of installation steps for bash and
              fish.

Now, every time you log in, it is checked whether this command was executed in
the last 4 hours. If so, it just terminates. Otherwise, it pulls the actual
version of ConfigShell.

#### Verifying Installation

If possible, log in to the host with a new terminal. On the local system, just
open another shell.

## Contact

You can contact me as Christian ENGEL via email: mailto:engel-ch@outlook.com
