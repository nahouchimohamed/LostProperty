extends JHTestCase
## JHTalkSounds: a speaker with a voice murmurs while their line is up; thoughts, unknown
## speakers and lines with a real recording stay silent; the murmur stops after the line.


func _clip(seconds: float) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(int(22050 * seconds) * 2)
	w.data = data
	return w


func _line(style: JHDialogueLine.Style, speaker: StringName) -> JHDialogueLine:
	var l := JHDialogueLine.new()
	l.style = style
	l.speaker_key = speaker
	l.text_key = &"x"
	return l


func test_talk_sounds() -> void:
	var v := JHVoice.new()
	v.speaker_key = &"speaker_test"
	v.clips = [_clip(0.25), _clip(0.3)]
	var ts := JHTalkSounds.new()
	ts.voices = [v]
	ts.bus = &"Master"
	tree.root.add_child(ts)
	await frames(2)
	EventBus.line_started.emit(_line(JHDialogueLine.Style.SPEECH, &"speaker_test"), 1.0)
	await frames(3)
	check(ts.is_talking(), "the speaker murmurs while their line is up")
	await tree.create_timer(1.3).timeout
	check(not ts.is_talking(), "the murmur stops when the line is over")
	EventBus.line_started.emit(_line(JHDialogueLine.Style.THOUGHT, &"speaker_test"), 1.0)
	await frames(3)
	check(not ts.is_talking(), "inner thoughts are silent")
	EventBus.line_started.emit(_line(JHDialogueLine.Style.SPEECH, &"speaker_other"), 1.0)
	await frames(3)
	check(not ts.is_talking(), "a speaker without a voice is silent")
	var rec := _line(JHDialogueLine.Style.SPEECH, &"speaker_test")
	rec.voice_file = "res://some_recording.ogg"
	EventBus.line_started.emit(rec, 1.0)
	await frames(3)
	check(not ts.is_talking(), "a line with its own recording gets no murmur")
	ts.queue_free()
	await frames(2)
