# blender -b --python extract_frames.py -- <video> <out_dir>
# Dumps every frame of a video to <out_dir>/frame_####.png using the sequencer.
import sys
import bpy

video, out_dir = sys.argv[sys.argv.index("--") + 1:][:2]

scene = bpy.context.scene
scene.sequence_editor_create()
strips = scene.sequence_editor.strips if hasattr(scene.sequence_editor, "strips") else scene.sequence_editor.sequences
strip = strips.new_movie("clip", video, channel=1, frame_start=1)

clip = bpy.data.movieclips.load(video)
w, h = clip.size
fps = clip.fps
print(f"VIDEO size={w}x{h} fps={fps} frames={strip.frame_final_duration}")

scene.render.resolution_x = w
scene.render.resolution_y = h
scene.render.resolution_percentage = 100
scene.render.fps = round(fps)
scene.frame_start = 1
scene.frame_end = strip.frame_final_duration
scene.view_settings.view_transform = "Standard" # the default AgX darkens the frames
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGB"
scene.render.filepath = out_dir.rstrip("/\\") + "/frame_"
bpy.ops.render.render(animation=True)
print("DONE")
