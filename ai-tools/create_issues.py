import os
import re
import subprocess
import json
import glob

# Add gh CLI to PATH
gh_path = r"C:\Program Files\GitHub CLI"
os.environ["Path"] = os.environ["Path"] + ";" + gh_path

base_dir = r"D:\Projects\MusicMahem\docs"

phase_map = {
    "01-phase-1-core-gameplay": "Phase 1: Core Gameplay",
    "02-phase-2-two-zone-polish": "Phase 2: Two-Zone Polish",
    "03-phase-3-audio-upload-autcharting": "Phase 3: Audio Upload & Auto-Charting",
    "04-phase-4-beatmap-editor": "Phase 4: Beatmap Editor",
    "05-phase-5-menu-system-persistence": "Phase 5: Menu System & Persistence",
    "06-phase-6-cat-theme-polish": "Phase 6: Cat Theme & Polish",
}

success_count = 0
fail_count = 0

phase_dirs = sorted([d for d in os.listdir(base_dir) if os.path.isdir(os.path.join(base_dir, d))])

for phase_key in phase_dirs:
    milestone = phase_map.get(phase_key)
    if not milestone:
        print(f"Skipping unknown phase: {phase_key}")
        continue

    # Extract label from phase key
    match = re.search(r"phase-(\d)", phase_key)
    label = f"phase-{match.group(1)}" if match else "phase-1"

    phase_dir_path = os.path.join(base_dir, phase_key)
    task_files = sorted(glob.glob(os.path.join(phase_dir_path, "task-*.md")))

    for task_file in task_files:
        with open(task_file, "r", encoding="utf-8") as f:
            content = f.read()

        # Extract title
        title_match = re.search(r"^# Task \d+ \u2014 (.+)", content, re.MULTILINE)
        task_name = title_match.group(1).strip() if title_match else ""

        # Extract summary
        summary_match = re.search(r"## Summary\s*\n(.*?)(?=\n##)", content, re.DOTALL)
        summary = re.sub(r'\r?\n', ' ', summary_match.group(1).strip()) if summary_match else ""

        # Extract acceptance criteria
        ac_matches = re.findall(r'- \[[ x]\] (.+)', content)
        ac = "\n".join(f"  - [ ] {line.strip()}" for line in ac_matches)

        title = f"[{phase_key}] {task_name}"

        body = f"## Summary\n{summary}\n\n## Acceptance Criteria\n{ac}\n\n## Source\nTask doc: `docs/{phase_key}/{os.path.basename(task_file)}`"

        try:
            result = subprocess.run(
                [os.path.join(gh_path, "gh.exe"), "issue", "create",
                 "--repo", "sidu7/MusicMahem",
                 "--title", title,
                 "--body", body,
                 "--label", label,
                 "--milestone", milestone],
                capture_output=True, text=True, timeout=30,
                env=os.environ
            )
            if "created" in result.stdout.lower() or result.returncode == 0:
                print(f"[OK] {title}")
                success_count += 1
            else:
                print(f"[WARN] {title} - {result.stdout or result.stderr}")
                fail_count += 1
        except subprocess.TimeoutExpired:
            print(f"[FAIL] {title} - timeout")
            fail_count += 1
        except Exception as e:
            print(f"[FAIL] {title} - {str(e)}")
            fail_count += 1

print(f"\n--- Bulk creation complete: {success_count} created, {fail_count} failed ---")
