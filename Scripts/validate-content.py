#!/usr/bin/env python3
import json
import os
import sys

VALID_ECG = {
    "sinus", "brady", "afib", "aflutter", "svt",
    "stemi", "pericarditis", "lbbb", "rbbb",
    "avblock2m1", "avblock3", "vtach", "torsade",
    "hyperkalemia", "wpw", "pacemaker",
}
VALID_LAB_STATUS = {"low", "normal", "high", "criticalLow", "criticalHigh"}
VALID_BLOCK_TYPES = {"text", "bullets", "table", "pearl", "redFlag", "practice", "ecg", "lab"}
VALID_DRILL_MODALITIES = {"ecg", "bga", "lab"}

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
content_dir = os.path.join(root, "Content")

errors = []

def check(cond, msg):
    if not cond:
        errors.append(msg)

with open(os.path.join(content_dir, "curriculum.json"), encoding="utf-8") as f:
    manifest = json.load(f)

phases = manifest["phases"]
check(len(phases) == 6, f"Expected 6 phases, got {len(phases)}")

seen_lesson_ids = set()
seen_card_ids = set()
seen_question_ids = set()
total_cards = 0
total_questions = 0
total_ecg_blocks = 0
total_lab_blocks = 0

for phase in phases:
    for ref in phase["lessons"]:
        lid = ref["id"]
        check(lid not in seen_lesson_ids, f"Duplicate lesson id: {lid}")
        seen_lesson_ids.add(lid)
        path = os.path.join(content_dir, "lessons", f"{lid}.json")
        if not os.path.exists(path):
            errors.append(f"Missing lesson file: {path}")
            continue
        with open(path, encoding="utf-8") as lf:
            lesson = json.load(lf)
        check(lesson.get("id") == lid, f"{lid}: id mismatch ({lesson.get('id')})")
        check(bool(lesson.get("title")), f"{lid}: missing title")
        check(bool(lesson.get("category")), f"{lid}: missing category")
        check(isinstance(lesson.get("minutes"), int) and lesson["minutes"] > 0, f"{lid}: invalid minutes")
        check(bool(lesson.get("clinicalHook")), f"{lid}: missing clinicalHook")
        check(bool(lesson.get("objective")), f"{lid}: missing objective")
        check(len(lesson.get("keyTakeaways", [])) >= 3, f"{lid}: <3 keyTakeaways")
        check(len(lesson.get("redFlags", [])) >= 2, f"{lid}: <2 redFlags")
        sections = lesson.get("sections", [])
        check(len(sections) >= 2, f"{lid}: <2 sections")
        for si, sec in enumerate(sections):
            check(bool(sec.get("title")), f"{lid}: section {si} missing title")
            blocks = sec.get("blocks", [])
            check(len(blocks) >= 1, f"{lid}: section {si} empty blocks")
            for bi, b in enumerate(blocks):
                bt = b.get("type")
                check(bt in VALID_BLOCK_TYPES, f"{lid}: section {si} block {bi} invalid type {bt}")
                if bt in {"text", "pearl", "redFlag", "practice"}:
                    check(bool((b.get("content") or "").strip()), f"{lid}: s{si}b{bi} empty content")
                elif bt == "bullets":
                    items = b.get("items") or []
                    check(len(items) > 0 and all(bool(str(x).strip()) for x in items), f"{lid}: s{si}b{bi} bad bullets")
                elif bt == "table":
                    cols = b.get("columns") or []
                    rows = b.get("rows") or []
                    check(len(cols) >= 2 and len(rows) >= 1 and all(len(r) == len(cols) for r in rows), f"{lid}: s{si}b{bi} bad table")
                elif bt == "ecg":
                    total_ecg_blocks += 1
                    check(b.get("ecgPreset") in VALID_ECG, f"{lid}: s{si}b{bi} invalid ecgPreset {b.get('ecgPreset')}")
                elif bt == "lab":
                    total_lab_blocks += 1
                    items = b.get("labItems") or []
                    check(len(items) >= 1, f"{lid}: s{si}b{bi} empty labItems")
                    for li in items:
                        check(li.get("status") in VALID_LAB_STATUS, f"{lid}: s{si}b{bi} invalid lab status {li.get('status')}")

        questions = lesson.get("questions", [])
        check(len(questions) >= 3, f"{lid}: <3 questions")
        for q in questions:
            total_questions += 1
            qid = q.get("id")
            check(qid and qid not in seen_question_ids, f"{lid}: bad/duplicate qid {qid}")
            seen_question_ids.add(qid)
            opts = q.get("options", [])
            ci = q.get("correctIndex", -1)
            check(len(opts) >= 2 and 0 <= ci < len(opts), f"{lid}/{qid}: invalid options/correctIndex")
            check(bool(q.get("explanation")), f"{lid}/{qid}: empty explanation")
            if q.get("ecgPreset") is not None:
                check(q["ecgPreset"] in VALID_ECG, f"{lid}/{qid}: invalid ecgPreset {q['ecgPreset']}")
            if q.get("labItems") is not None:
                for li in q["labItems"]:
                    check(li.get("status") in VALID_LAB_STATUS, f"{lid}/{qid}: invalid lab status {li.get('status')}")

        cards = lesson.get("cards", [])
        check(len(cards) >= 5, f"{lid}: <5 cards")
        for c in cards:
            total_cards += 1
            cid = c.get("id")
            check(cid and cid not in seen_card_ids, f"{lid}: bad/duplicate cid {cid}")
            seen_card_ids.add(cid)
            check(bool(c.get("front")) and bool(c.get("back")) and bool(c.get("tag")), f"{lid}/{cid}: incomplete card")

with open(os.path.join(content_dir, "cases.json"), encoding="utf-8") as cf:
    cases = json.load(cf)["cases"]
check(len(cases) == 18, f"Expected 18 cases, got {len(cases)}")
for c in cases:
    for st in c["steps"]:
        if st.get("ecgPreset") is not None:
            check(st["ecgPreset"] in VALID_ECG, f"{c['id']}/{st['id']}: invalid ecgPreset {st['ecgPreset']}")
        if st.get("labItems") is not None:
            for li in st["labItems"]:
                check(li.get("status") in VALID_LAB_STATUS, f"{c['id']}/{st['id']}: invalid lab status {li.get('status')}")
        check(0 <= st["correctIndex"] < len(st["options"]), f"{c['id']}/{st['id']}: bad correctIndex")

with open(os.path.join(content_dir, "drills.json"), encoding="utf-8") as df:
    drills = json.load(df)["drills"]
check(len(drills) >= 42, f"Expected >= 42 drills, got {len(drills)}")
seen_drill_ids = set()
ecg_drill_presets = set()
for d in drills:
    did = d.get("id")
    check(did and did not in seen_drill_ids, f"Bad/duplicate drill id: {did}")
    seen_drill_ids.add(did)
    mod = d.get("modality")
    check(mod in VALID_DRILL_MODALITIES, f"{did}: invalid modality {mod}")
    check(bool(d.get("clinicalContext")) and bool(d.get("question")) and bool(d.get("diagnosisTitle")) and bool(d.get("immediateAction")), f"{did}: missing text fields")
    check(len(d.get("keyFindings", [])) >= 2, f"{did}: <2 keyFindings")
    opts = d.get("options", [])
    ci = d.get("correctIndex", -1)
    check(len(opts) == 4 and 0 <= ci < 4, f"{did}: must have 4 options & valid correctIndex")
    if mod == "ecg":
        check(d.get("ecgPreset") in VALID_ECG, f"{did}: invalid ecgPreset {d.get('ecgPreset')}")
        ecg_drill_presets.add(d.get("ecgPreset"))
    else:
        items = d.get("labItems") or []
        check(len(items) >= 2, f"{did}: empty/tiny labItems")
        for li in items:
            check(li.get("status") in VALID_LAB_STATUS, f"{did}: invalid lab status {li.get('status')}")
check(ecg_drill_presets == VALID_ECG, f"ECG drills missing presets: {VALID_ECG - ecg_drill_presets}")

with open(os.path.join(content_dir, "pager.json"), encoding="utf-8") as pf:
    pager_scenarios = json.load(pf)["scenarios"]
check(len(pager_scenarios) >= 20, f"Expected >= 20 pager scenarios, got {len(pager_scenarios)}")
seen_pager_ids = set()
for ps in pager_scenarios:
    pid = ps.get("id")
    check(pid and pid not in seen_pager_ids, f"Bad/duplicate pager id: {pid}")
    seen_pager_ids.add(pid)
    calls = ps.get("calls", [])
    check(len(calls) == 3, f"{pid}: expected 3 calls")
    check({c.get("priorityRank") for c in calls} == {1, 2, 3}, f"{pid}: ranks must be 1,2,3")
    check(len({c.get("id") for c in calls}) == 3, f"{pid}: duplicate call ids")
    opts = ps.get("phoneOrderOptions", [])
    ci = ps.get("phoneOrderCorrectIndex", -1)
    check(len(opts) == 4 and 0 <= ci < 4, f"{pid}: invalid phoneOrderOptions/correctIndex")
    check(bool(ps.get("phoneOrderFeedback")) and bool(ps.get("oberarztPearl")), f"{pid}: missing feedback/pearl")

with open(os.path.join(content_dir, "reference.json"), encoding="utf-8") as rf:
    ref_cats = json.load(rf)["categories"]
check(len(ref_cats) >= 6, f"Expected >=6 ref categories, got {len(ref_cats)}")
total_ref_items = sum(len(cat["items"]) for cat in ref_cats)

if errors:
    print(f"FAILED with {len(errors)} error(s):")
    for e in errors:
        print("  -", e)
    sys.exit(1)

print(
    f"ALL CONTENT VALID!\n"
    f"  Phases:        {len(phases)}\n"
    f"  Lessons:       {len(seen_lesson_ids)}\n"
    f"  Flashcards:    {total_cards}\n"
    f"  Quiz Qs:       {total_questions}\n"
    f"  ECG Visuals:   {total_ecg_blocks} (+ 16 presets in Atlas/Drills/Live Monitor)\n"
    f"  Lab Panels:    {total_lab_blocks}\n"
    f"  Cases:         {len(cases)}\n"
    f"  Pager Shifts:  {len(pager_scenarios)}\n"
    f"  Blind Drills:  {len(drills)} (ECG={len(ecg_drill_presets)}, BGA={sum(1 for d in drills if d['modality']=='bga')}, Lab={sum(1 for d in drills if d['modality']=='lab')})\n"
    f"  Kitteltasche:  {len(ref_cats)} categories ({total_ref_items} items)"
)
