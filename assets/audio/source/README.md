# Cobie Nukem audio sources

## Off the Lead

The Blue Hour suite, weather, footsteps, Cobie and interface sounds are original
work for this project. All 114 WAVs come from locally authored notes, equations,
impulses and seeded noise. They use no field recordings, samples, performances,
speech, voice models or external music. The G, B♭, D call in the field takes its
key from the project's existing title track *Mud on the Seats*. Cobie's answer
after claiming the Golden Ball turns the middle note up to B natural.

| Mission | Piece | Tempo | Sound |
| --- | --- | ---: | --- |
| Salmon Creek | Good Dog, Bad Sign | 128 | Bent reed over muted guitar, answered by low brass and steel plate |
| Vancouver | Last Boat Across | 120 | Electric tines, swung rail beats and a high bell |
| Mount Hood | White Pines | 112 | Whistle, distant chimes and toms grouped in threes |
| Ventura | Rip Current | 140 | Surf tremolo, bright wire and short cymbal swells |
| Moon | Earth in the Rearview | 100 | Glass arpeggios and suspended fifths |

The 49 four-bar phrases share tempo and bar lines within each map. Two music
voices crossfade in equal power. A return to an interrupted cue takes the
next arrangement at the current beat. Victory starts on a fresh downbeat,
plays its fanfare once, then settles into the scorecard groove. A third voice
changes between 20 rooms, fading at doorways. Independent weather lengths
keep the wind, drips and machinery from tracking the downbeat.

* `bluehour_score.py` contains the five charts, melodies, replies, percussion
  patterns, counterpoint and coda. Each step represents one sixteenth note.
* `bluehour_instruments.py` renders the rhythm section, leads, cabinet
  filtering, reflections and circular mix.
* `bluehour_foley.py` builds the 20 rooms, three barks, 30 paw contacts on
  ten floors, three collectible pops and nine short interface cues.
* `build_bluehour_audio.py` prints 44.1 kHz mono PCM masters and checks the
  import settings. Godot uses QOA and explicit forward loops for all 69
  sustained sounds. Short one-shots stay PCM.

From the project root with Python 3.11 and NumPy 2.1.2, render the suite or
verify its committed bytes and the complete WAV ledger.

```sh
python3 -B assets/audio/source/build_bluehour_audio.py
python3 -B assets/audio/source/build_bluehour_audio.py --check
(cd assets/audio && shasum -a 256 -c SHA256SUMS.txt)
```

After importing in Godot 4.7, run the director, presentation and imported
audio unit tests. For a real-time mixer check use the project safe runner,
a fresh isolated profile and `--headless --max-fps 60 --script res://tests/diagnostic/blue_hour_mix.gd`.
The optional `-- --dump-score` saves stereo float32 in `COBIE_TEST_SAVE_ROOT`.
The diagnostic schedules cues at known times to exercise transitions, long
holds, volume and silence. A live route with a listener, positional effects
and input still needs separate review.

## Other original tracks and effects

`build_mud_on_the_seats.py` makes the stereo title theme.
`generate_production_sfx.py` owns 81 short effects for equipment, enemies,
the Hound, Walker and Vancouver set pieces. It uses the Python standard
library. `build_salmon_facility_audio.py`, `build_salmon_impound_sound.py`
and `build_salmon_iris_sound.py` own the facility, theft and iris cues.
Regenerate the relevant sources before running the suite renderer to update
`assets/audio/SHA256SUMS.txt` for the full project.
