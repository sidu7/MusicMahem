# Task 2 — Threading Support

## Summary
Implement threading support via `WorkerThreadPool` for beat detection to prevent UI freezing during analysis.

## Description
Beat detection is computationally intensive and can take several seconds for a 3-minute song. Without threading, the game would freeze during analysis. This task sets up a worker thread to run beat detection asynchronously and notify the main thread when complete.

## Acceptance Criteria
- [ ] Beat detection runs on a background `WorkerThread`.
- [ ] Main thread remains responsive (UI doesn't freeze) during analysis.
- [ ] Progress updates are emitted on the main thread at regular intervals (e.g., every 10%).
- [ ] Thread completion signal (`_on_detection_complete`) is emitted on the main thread.
- [ ] Thread is properly cleaned up (joined) after completion.
- [ ] Graceful cancellation if user aborts the upload mid-analysis.
- [ ] Thread pool reuses workers rather than spawning new threads per detection.

## Implementation Notes
- Use Godot 4's `WorkerThreadPool.add_task()` API.
- Progress callback: `func _on_progress(pct: float) -> void` emitted via `push_warning` or custom signal.
- Store thread reference for cancellation: `WorkerThreadPool.wait_for_thread_completion(thread_id)`.
- Beat detection function runs as a static method or separate `BeatDetector` instance.
- After completion, pass detected beats to the beatmap generator on the main thread.
- Display a progress bar in the upload wizard during analysis.

## Dependencies
- Phase 3: Task 1 (Beat Detector)
