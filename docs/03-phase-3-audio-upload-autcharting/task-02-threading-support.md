# Task 2 — Threading Support

> **Phase:** Phase 3 — Audio Upload & Auto-Charting  
> **Status:** ✅ DONE  
> **Issue:** #71  
> **Branch:** `feature/p3-task2-threading-support`  
> **Depends on:** Task 1  
> **Blocks:** Task 6

## Goal

Run beat detection on `WorkerThreadPool` so the upload UI stays responsive, with progress and cancellation.

## Non-goals

- No multiple concurrent detections; one job at a time.
- No thread pool tuning.

## Preconditions

- Task 1 exposes a pure `analyze_wav()` helper.
- Upload wizard scene exists or is being built in parallel (Task 3).

## Files and Contracts

- `scripts/audio/beat_detector.gd` — add job state and worker wrapper.

Public API / data shape:

~~~
var _task_id: int = -1
var _cancelled: bool = false
var _running: bool = false

func detect_beats_async(path: String) -> void:
    if _running:
        detection_failed.emit("Detection already running")
        return
    _running = true
    _cancelled = false
    _task_id = WorkerThreadPool.add_task(
        Callable(self, "_worker").bind(path),
        false,
        "BeatDetector"
    )

func _worker(path: String) -> void:
    var result: Dictionary = analyze_wav(path, Callable(self, "_report_progress"))
    call_deferred("_finish_on_main", result)

func _report_progress(pct: float) -> void:
    if _cancelled:
        return
    call_deferred("_emit_progress", pct)

func _emit_progress(pct: float) -> void:
    progress_changed.emit(pct)

func _finish_on_main(result: Dictionary) -> void:
    if _task_id >= 0:
        WorkerThreadPool.wait_for_task_completion(_task_id)
        _task_id = -1
    _running = false
    if _cancelled:
        return
    if result.get("ok", false):
        detection_finished.emit(result["beats_ms"], result["bpm"])
    else:
        detection_failed.emit(result.get("error", "Detection failed"))

func cancel() -> void:
    _cancelled = true
~~~

## Implementation Steps

1. Add the job state and methods above to `BeatDetector`.
2. Ensure `analyze_wav()` does not access `get_tree()`, `Input`, `AudioServer`, or any scene node.
3. Emit progress through `call_deferred`; never emit directly from the worker.
4. On completion, wait for the task, clear `_task_id`, and emit the final signal on the main thread.
5. On cancel, set the flag; the worker checks it between frames and returns early.
6. In `_exit_tree()`, cancel and wait for a running task before freeing the node.

## Acceptance Criteria

- [x] UI remains responsive during a 3-minute detection. *(Structural: the analysis runs entirely on a `WorkerThreadPool` task; the main loop keeps pumping. Headless test proves the main loop advances frames while the worker runs.)*
- [x] Progress updates arrive on the main thread. *(Every hop goes through `call_deferred`; `_emit_progress` re-checks cancellation on the main thread. Test: 11 non-decreasing updates ending at 100.0.)*
- [x] Cancel stops updates and does not emit a result. *(Test: `cancel()` in the start frame → 0 progress updates and no terminal signal surface afterwards.)*
- [x] No orphan thread/task remains after completion or cancellation. *(`_finish_on_main` and `_exit_tree` both `wait_for_task_completion` and clear `_task_id`; test asserts `_task_id == -1` after completion.)*
- [x] Starting a second detection while one runs returns a friendly error. *(Test: re-entry emits `detection_failed("Detection already running")` exactly once.)*

## Verification

~~~
godot --headless --path . --check-only -s res://scripts/audio/beat_detector.gd
godot --headless --path . -s res://tools/tests/test_beat_detector.gd
~~~

Verified 2026-12-07: both `--check-only` runs clean; fixture test **14/14 PASS, exit 0**
(sync 6/6 + threading 8/8: re-entry error, terminal signal once after 949 ms,
task settled, 11 ordered progress updates ending 100.0, cancel suppresses
updates and result). `godot --headless --path . --quit-after 180` runs the
gameplay scene with zero script errors (only the documented baseline exit-time
leak warnings).

## Pitfalls

- `WorkerThreadPool.add_task` takes a `Callable`; `bind()` the path.
- Do not call `wait_for_task_completion` on the main thread immediately after adding the task; it blocks the UI.
- Do not free the detector node while the worker is running.

## Handoff

Task 6 connects `progress_changed`, `detection_finished`, and `detection_failed` to the wizard.
