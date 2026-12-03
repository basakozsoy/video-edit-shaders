# Shader Edit Skills

A reusable agent skill for editing video clips with WebGL2 fragment shaders. Each frame is a texture; a shader selects the subject, changes its lighting, optics and material on the GPU, and a state buffer tracks it and measures the clip so the result matches it. The included studio contains five localized edits and one whole-frame operator with eleven styles.

![Six shader-rendered video edits](examples/six-video-edits.jpg)

## Release film

[Watch Shader Edit Skills](release/shader-edit-skills-1080p.mp4?raw=1) · [Download the thumbnail](release/shader-edit-skills-thumbnail.jpg)

The 51-second film plays each clip, wipes to the selection matte the shader computes and then to its output, beside the GLSL that finds the subject. It ends on the host's single blend with the mix swept from 0 to 1. Every frame is captured directly from WebGL2. It has no sound.

## Use the skill

In Claude Code, an account with access to the repository can install the plugin with these commands.

```text
/plugin marketplace add basakozsoy/video-edit-shaders
/plugin install shader-video-editing@shader-video-editing
```

For a folder-based install, copy `skills/shader-video-editing` into your project's `.claude/skills/` directory for Claude Code, or into `~/.codex/skills/` for Codex. The [skill](skills/shader-video-editing/SKILL.md) includes runnable GLSL and a guide to fitting each operator to a new clip.

Example request: "Use shader-video-editing to turn the balloon in this clip into a soap bubble, and show me the selection matte before the final render."

## Run the examples

From the studio directory, run an operator with Python, Playwright, Chromium and ffmpeg. The result is written to `renders/`.

```sh
cd skills/shader-video-editing/assets/studio
python3 tools/render.py shaders/soap-bubble.glsl
python3 tools/render.py shaders/soap-bubble.glsl --still 0 80 157 --view matte
python3 tools/render.py shaders/coast-styles.glsl --define STYLE=1
```

## Verify a change

From the studio directory, with Pillow and glslangValidator as well. Set `CHROME` to your Chromium executable when using another browser installation.

```sh
python3 tools/verify.py
```

Source clips were generated with MiniMax H3 Max on fal. The examples adapt routines from [Shader Skills](https://github.com/gokayfem/shader-skills), and the skill looks for effects in [GLSL Studies](https://github.com/gokayfem/glsl-studies). [Attribution and bundled licenses](skills/shader-video-editing/assets/studio/CREDITS.md).
