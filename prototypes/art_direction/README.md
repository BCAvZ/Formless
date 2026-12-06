# Art direction prototype (Dec 2026)

Throwaway mock-ups for choosing the new look. Not wired into the game yet.

| Scene | What it shows |
|---|---|
| `lineup.tscn` | The "living body" in all five forms side by side (blob → legs → arms → head → eyes) |
| `morph.tscn` | One body growing through all five forms |
| `joy_mock.tscn` / `joy_walk.tscn` | A Joy screen with the proposed environment look (still / walking) |

How it works, in one breath: `living_body.gd` builds a small skeleton of circles and
capsules every frame (with spring-driven jiggle lobes and simple IK for legs/arms);
`living_body.gdshader` turns that skeleton into one gooey, glowing body using a
signed distance field and a smooth-min blend. Lower blend = more structure.

Open any scene in the Godot editor and press F6 to play it.
