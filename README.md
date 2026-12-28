godot-csound-distrho
====================

![godot-csound-distrho](./images/godot_csound_distrho.png)

[![builds](https://github.com/nonameentername/godot-csound-distrho/actions/workflows/builds.yml/badge.svg)](https://github.com/nonameentername/godot-csound-distrho/actions/workflows/builds.yml)

Godot addon for [csound-distrho](https://github.com/nonameentername/csound-distrho), enabling self-contained LV2, VST3, CLAP, and AU Csound audio plugin exports with Godot Web UIs.

## Projects using godot-csound-distrho

* [godot-csound-distrho-example](https://github.com/nonameentername/godot-csound-distrho-example) - A minimal Godot + Csound DISTRHO synthesizer plugin example.

How to Install
--------------

Download the latest [release](https://github.com/nonameentername/godot-csound-distrho/releases/latest) and extract it into your Godot project (`addons/csound_distrho/`).

How to Build
------------

This project uses Docker to build the Godot `.pck` resource provider for different platforms (Ubuntu/Linux, Windows via MinGW, and macOS via osxcross) and downloads the matching `csound-distrho` plugin templates.
The build scripts were developed using Ubuntu (x86_64).

## Instructions

1. Install Docker using apt:

```bash
sudo apt install docker.io
```

2. Add user to docker group:

```bash
sudo usermod -a -G docker $USER
```

3. Build project using make:

```bash
# download csound-distrho templates and build all platforms
make all

# download csound-distrho templates only
make download-templates

# build for ubuntu
make ubuntu

# build for windows
make mingw

# build for macOS
make osxcross
```
