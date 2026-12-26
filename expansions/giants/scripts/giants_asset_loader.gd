extends RefCounted
## Runtime asset loader for GLB models, PNG textures, and WAV audio.
## Works seamlessly BOTH inside Godot Editor (imported resources) AND in headless
## CLI runs where .godot/imported/ has not been generated yet.

const BASE_PATH := "res://expansions/giants/assets"


static func load_glb_scene(filename: String) -> Node3D:
	var res_path := "%s/models/%s" % [BASE_PATH, filename]
	# Prefer runtime GLTFDocument buffer load when editor import cache is absent,
	# and fall back to ResourceLoader when packed/exported.
	if FileAccess.file_exists(res_path):
		var bytes := FileAccess.get_file_as_bytes(res_path)
		if bytes.size() > 0:
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			var err := doc.append_from_buffer(bytes, "", state)
			if err == OK:
				var generated := doc.generate_scene(state)
				if generated is Node3D:
					return generated as Node3D
	if ResourceLoader.exists(res_path):
		var packed := ResourceLoader.load(res_path)
		if packed is PackedScene:
			var inst := (packed as PackedScene).instantiate()
			if inst is Node3D:
				return inst as Node3D
	return null


static func load_texture(filename: String) -> Texture2D:
	var res_path := "%s/textures/%s" % [BASE_PATH, filename]
	if ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is Texture2D:
			return res as Texture2D
	if FileAccess.file_exists(res_path):
		var img := Image.new()
		var err := img.load(ProjectSettings.globalize_path(res_path))
		if err == OK:
			return ImageTexture.create_from_image(img)
	return null


static func load_wav(filename: String) -> AudioStreamWAV:
	var res_path := "%s/audio/%s" % [BASE_PATH, filename]
	if ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is AudioStreamWAV:
			return res as AudioStreamWAV
	if not FileAccess.file_exists(res_path):
		return null
	var bytes := FileAccess.get_file_as_bytes(res_path)
	if bytes.size() < 44:
		return null
	# Parse standard PCM 16-bit WAV header cleanly for headless/unimported playback
	var channels := bytes.decode_u16(22)
	var sample_rate := bytes.decode_u32(24)
	var bits := bytes.decode_u16(34)
	var data_offset := 36
	while data_offset + 8 < bytes.size():
		var chunk_id := bytes.slice(data_offset, data_offset + 4).get_string_from_ascii()
		var chunk_size := bytes.decode_u32(data_offset + 4)
		if chunk_id == "data":
			var pcm := bytes.slice(data_offset + 8, mini(bytes.size(), data_offset + 8 + chunk_size))
			var stream := AudioStreamWAV.new()
			stream.format = AudioStreamWAV.FORMAT_16_BITS if bits == 16 else AudioStreamWAV.FORMAT_8_BITS
			stream.mix_rate = int(sample_rate)
			stream.stereo = (channels == 2)
			stream.data = pcm
			return stream
		data_offset += 8 + int(chunk_size)
	return null
