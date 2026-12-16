---
name: student-test-pack
description: Make printable tutoring material as PDFs, with answer keys, worked solutions, study guides and practice papers. Use when the user attaches a student's worksheet, school test, slides or topic list, or asks for answers with explanations, a summary, practice questions or a new question set for a student.
---

# Student test pack

The user is a private tutor who prints these for a student. They need to be right, complete and easy to teach from.

## 1. Scope

When the user names the pieces, make those. Otherwise make the full pack:

| Piece | File | When |
|---|---|---|
| Answer key | `answer-key` | they gave a paper with questions |
| Study guide | `study-guide` | always |
| Practice paper | `practice` | always |
| Worked solutions | `practice-solutions` | with every practice paper, asked for or not |

Folder: `~/prog/small/chat/notes/<student>/<student>-<subject>/`. Look there first. Earlier packs show the student's level and which questions were already used. A second set is harder and repeats nothing.

Write the **syllabus list**: every chapter and topic from the user's message, the paper and the slides. Ask which student when it isn't clear. Missing chapters: work from the document and say which topics you took from it.

## 2. Read the source

Render each page to an image and look at every diagram, graph and scale up close: readings taken from extracted text alone are wrong too often. Convert `.ppt` with `soffice --headless --convert-to pdf`. If the document already has an answer key, solve it yourself first, then compare and report differences.

## 3. Write

Start each file from [`assets/template.html`](assets/template.html): copy it, then replace its sample content. It holds the print styles for all four pieces. Starting from another student's finished file once leaked a whole biology paper into an ICT one.

- **Answer key and worked solutions**: numbered steps with the reason for each, the answer in a box, and a trap note where students usually slip. Explain why the wrong options are wrong when they're tempting.
- **Study guide**: the ideas worth the most marks first, then each topic with a worked example, its traps and the definitions word for word as the mark scheme wants them. Ends with a one-page recap.
- **Practice paper**: same style, level and mark layout as the school's paper, with new numbers and contexts. Every topic on the syllabus list gets questions, easy ones first. Made-up names in questions.

Use the school's level and notation (Cambridge Lower Secondary unless the paper shows otherwise) and don't use methods the class hasn't met.

## 4. Check

1. **Answers**: work every answer out again, separately from writing it. Run the calculations in Python. A multiple-choice question has exactly one right option.
2. **Coverage**: every item on the syllabus list maps to question numbers and a study guide section. Fill the gaps before showing anything.
3. **Marks** add up to the total on the cover.
4. **Pages**: `scripts/build-pdf.sh <file.html>…` makes the PDFs and an image of every page. Look at all of them: boxes split or pushed onto their own page, an answer key spilling a few lines onto an extra page, answers visible beside questions, another student's or subject's content. Fix and rebuild until clean.

## 5. Report

Links to the PDFs first, then the coverage table (topic, questions, study guide section), total marks, and anything in the school's paper that looks wrong. Then the two or three things this student should practise first.
