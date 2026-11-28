#!/usr/bin/env python3
import json
import os
import sys

VALID_ECG = {"sinus", "afib", "stemi", "avblock3", "vtach", "hyperkalemia", "lbbb", "svt", "brady"}
VALID_LAB_STATUS = {"low", "normal", "high", "criticalLow", "criticalHigh"}
VALID_BLOCK_TYPES = {"text", "bullets", "table", "pearl", "redFlag", "practice", "ecg", "lab"}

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
check(len(cases) == 12, f"Expected 12 cases, got {len(cases)}")
for c in cases:
    for st in c["steps"]:
        if st.get("ecgPreset") is not None:
            check(st["ecgPreset"] in VALID_ECG, f"{c['id']}/{st['id']}: invalid ecgPreset {st['ecgPreset']}")
        if st.get("labItems") is not None:
            for li in st["labItems"]:
                check(li.get("status") in VALID_LAB_STATUS, f"{c['id']}/{st['id']}: invalid lab status {li.get('status')}")
        check(0 <= st["correctIndex"] < len(st["options"]), f"{c['id']}/{st['id']}: bad correctIndex")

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
    f"  ECG Visuals:   {total_ecg_blocks}\n"
    f"  Lab Panels:    {total_lab_blocks}\n"
    f"  Cases:         {len(cases)}\n"
    f"  Kitteltasche:  {len(ref_cats)} categories ({total_ref_items} items)"
)
