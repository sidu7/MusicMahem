# Task 3 — Hit Sparkle Effects

## Summary
Add sparkle/particle effects that appear on successful note hits for visual flair.

## Description
When a note is hit, small sparkle particles burst outward from the hit zone. These particles are cat-themed (e.g., tiny stars shaped like cat faces or paw prints) and add a satisfying "pop" to each hit.

## Acceptance Criteria
- [ ] Sparkles spawn at the hit zone position on a successful hit.
- [ ] LEFT hits produce red sparkles; RIGHT hits produce blue sparkles.
- [ ] 5–8 particles per hit, flying outward in a radial pattern.
- [ ] Particles fade out and shrink over ~0.5s.
- [ ] Each sparkle is a small star or cat-face shape.
- [ ] Effects don't impact performance (use a particle pool for efficiency).
- [ ] Sparkles appear behind the judgment text but in front of the drum.

## Implementation Notes
- Use `CPUParticles2D` for efficient particle rendering.
- Create two particle scenes: `sparkle_left.tscn` (red) and `sparkle_right.tscn` (blue).
- Particle texture: a small star drawn via `TextureRect` or custom `CanvasItem` draw call.
- Emit particles on `note.hit()` signal:
  ```gdscript
  var sparkle_scene := preload("res://scenes/sparkle_left.tscn")
  var sparkle: CPUParticles2D = sparkle_scene.instantiate()
  add_child(sparkle)
  ```
- Set particle lifetime: 0.5s, emission rate: 16/sec, initial velocity: 100px/s outward.
- Use `one_shot = true` for particles that auto-destruct after emission.
- Consider a particle pool (reuse particle nodes) if spawning many particles causes GC pressure.

## Dependencies
- Phase 2: Task 4 (Hit Effect)
