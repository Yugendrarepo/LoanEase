# Build prompts: LoanEase

What to paste into Claude Code to build LoanEase, step by step. It follows the pattern of the Claude workshop guide: prompt, check, "you are done when", then the next step.

The detail of each task (goal, limits, checks) is in `build-tasks.md`. This file only has what you paste and what you do yourself, so nothing is written twice.

## How each step works

1. Type `/clear`, so the last task is not sent again with every message.
2. Set the model shown for the step with `/model`.
3. Paste the prompt. Read the brief Claude shows before it changes anything.
4. Paste the check. Move on only when every line starts with ✅.

Work in the `POC project` folder, not its parent: the parent uses a different default org.

## Part 1: Set up once

### Step 1: Make the BRD searchable

Claude can then look up one rule instead of reading all 54 pages.

- **Model:** Sonnet
- **Status:** done on 2026-12-15. Repeat it only if the BRD changes.
- **Before you paste:** check that `LoanEase-BRD.pdf` is in your Downloads folder.

Prompt:

```
Convert LoanEase-BRD.pdf in my Downloads folder to text with pdftotext -table and save it as Requirements/brd.txt. The PDF's narrow table columns split IDs over two lines (for example "US-" on one line and "18" on the next). Write a short script that puts each full ID at the start of its table row, and change nothing else. Do not print the document. Then make the first Git commit of this project, after checking that no passwords, tokens or org login files are included. When you are done, stop. Do not suggest or start the next task.
```

Check it:

```
Check your work by searching the file, not from memory. Reply with one line per item, starting with ✅ or ❌, then one short reason. If any line is ❌, fix it and check again. Items: (1) Requirements/brd.txt exists, (2) searching for US-18, US-21, BR-30, FR-21 and UAT-05 each finds the right row, (3) no table row still has a split ID, (4) the commit exists and contains no secrets.
```

**You are done when:** a search for `US-21` in `Requirements/brd.txt` finds that user story.

### Step 2: Answer the open questions

Nine questions in `build-tasks.md` block later tasks. Answering them together saves a stop in each task.

- **Model:** Sonnet
- **Before you paste:** read the questions table in `build-tasks.md`. Change the prompt wherever you disagree with a suggested answer.

Prompt:

```
Read only the "Questions to answer first" table in Requirements/build-tasks.md. I accept the suggested answers for Q1, Q3, Q4, Q5, Q6, Q7 and Q8. For Q2, count the free Salesforce licences in the LoanEase org. For Q9, check the official Salesforce documentation and give me the link. Show me what you found for Q2 and Q9 and recommend an answer. Then add an "Answer" column to the table and fill it in, leaving Q2 and Q9 as "Waiting for user". Change nothing else. When you are done, stop. Do not suggest or start the next task.
```

After Claude finishes: reply with your answers to Q2 and Q9, and ask Claude to write them in the table.

Check it:

```
Check your work by reading the file and querying the org, not from memory. Reply with one line per item, starting with ✅ or ❌, then one short reason. If any line is ❌, fix it and check again. Items: (1) all nine questions have an answer, (2) the Q2 answer matches the licence count in the org, (3) the Q9 answer has a link to a Salesforce page, (4) nothing else in the file changed.
```

**You are done when:** no question says "Waiting for user".

### Step 3: Finish T01

The two formulas are already corrected in the local files. They still need to be tested, deployed and recorded.

- **Model:** Sonnet

Prompt:

```
Finish task T01 in Requirements/build-tasks.md. Read only "Rules for every task" and the T01 section of that file. The formulas in EMI_Amount__c and Age__c are already changed in the local files, and a backup is in ../backups/2026-12-15-before-T01. Compare both local formulas with the backup and tell me what changed. Check whether the org already has the new formulas. If not, run a check-only deployment of those two fields to the LoanEase org, show me the result and ask me before you deploy. When you are done, stop. Do not suggest or start the next task.
```

Check it, after you have approved the deployment:

```
Run the T01 checks with scripts/apex/admin-rollback-tests.apex in the LoanEase org. Save the full output to a temporary file and show me only the lines for the T01 checks. Reply with one line per check, starting with ✅ or ❌, then one short reason. If any line is ❌, find the cause, make the smallest fix and check again. Then update the results in QA/test-scenarios.md and the status table in Requirements/build-tasks.md, and commit.
```

**You are done when:** a loan of 5 lakh at 12.5% for 36 months shows an EMI of 16,727 in the org.

### Step 4: Create your skill

A skill is a set of saved instructions. This one holds the working method, so every later prompt is one line.

- **Before you paste:** stay in the same session as Step 3. The prompt says "what we just did". Do not type `/clear` first.

Prompt:

```
Create a project skill called loan-task in .claude/skills/loan-task/SKILL.md from what we just did for T01. Keep it under 50 lines. Set disable-model-invocation: true, so it loads only when I type it. It takes a mode and a task ID, for example "/loan-task build T02".

For every mode: read only "Rules for every task", that task's section and the answers it needs from Requirements/build-tasks.md. Never read that whole file or the whole BRD: search Requirements/brd.txt for the IDs the task lists and read only the lines around them. Save long command output to a temporary file and show only the status, the failures and the lines that matter. Follow CLAUDE.md. Stop at the end of the mode.

build: show the brief, create or change the local files, then list the changed files.
deploy: follow the deployment steps in CLAUDE.md, show the check-only result and ask me before deploying.
check: run every check in the task's section, reply with one ✅ or ❌ line per check, fix and check again as the rules say, update QA/test-scenarios.md, the status table and the documentation, then commit.

When you are done, stop. Do not suggest or start the next task.
```

After Claude finishes: type `/reload-skills`.

Check it:

```
Check your work by reading the file, not from memory. Reply with one line per item, starting with ✅ or ❌, then one short reason. If any line is ❌, fix it and check again. Items: (1) .claude/skills/loan-task/SKILL.md exists and is under 50 lines, (2) it has a name, a description and disable-model-invocation: true, (3) it has the three modes build, deploy and check, (4) it says to read only the task's own section and to search the BRD, (5) deploy asks me first, (6) it does not repeat the rules in CLAUDE.md or build-tasks.md.
```

**You are done when:** typing `/loan-task` shows your skill in the list.

## Part 2: Build it

Every task from here uses the same three prompts. Change only the task ID:

```
/loan-task build T02
```

```
/loan-task deploy T02
```

```
/loan-task check T02
```

Do the tasks in this order. Type `/clear` before each `build`, not between `build`, `deploy` and `check`.

### Fix what is built

| Task | What | Model | What you do yourself | You are done when |
|---|---|---|---|---|
| T02 | Status and rejection rules | Opus | | Rejecting without a reason is blocked, and nobody can set Approved by hand |
| T03 | Support Agent access | Sonnet | Log in as a Support Agent and look at an applicant | PAN, income and date of birth are not visible |
| T04 | Users and approval process | Sonnet | Say yes to activating. Approve the test loans, logged in as each approver | 8 lakh needs one approval and 12 lakh needs two |

Finish T02 before T04: approval steps cannot be added or removed once the process has been activated.

### Application and credit

| Task | What | Model | What you do yourself | You are done when |
|---|---|---|---|---|
| T05 | Apex foundation | Opus | | Switching a trigger off in its setting stops its logic |
| T06 | Applicant rules | Sonnet | | A lower-case PAN is stored in upper case |
| T07 | Application rules | Opus | | A new application gets its rate, limits and officer |
| T08 | EMI calculator | Sonnet | Move the sliders on the page | The calculator and the record show the same EMI |
| T09 | Emails | Sonnet | Set Email Deliverability to All Email in Setup. Open the test emails | Submitting a loan sends one email |
| T10 | Documents | Opus | Upload a file on the page | Verifying the last document ticks Documents Verified |
| T11 | KYC check | Sonnet | Have the mock KYC service address ready | A valid PAN shows Valid |
| T12 | Credit check | Opus | Have the mock bureau address ready | PAN ZABCD1234E scores 550 and is rejected with a reason |

### Approval to closure

| Task | What | Model | What you do yourself | You are done when |
|---|---|---|---|---|
| T13 | After approval | Sonnet | Approve a loan, logged in as the approver | Operations gets one task and the officer sees the pop-up |
| T14 | Disbursement and EMI schedule | Opus | | 5 lakh for 36 months creates 1 account and 36 EMIs |
| T15 | Payments and closure | Opus | | Paying every EMI closes the loan |
| T16 | Nightly and daily jobs | Opus | Say yes to scheduling the jobs | An EMI due yesterday becomes Overdue |
| T17 | Withdrawal | Sonnet | | Withdraw is hidden from Approved onwards |

### Screens, partners and service

| Task | What | Model | What you do yourself | You are done when |
|---|---|---|---|---|
| T18 | Partner API | Sonnet | Run the Postman collection | Valid, invalid, duplicate and unknown requests return 201, 400, 409 and 404 |
| T19 | Applicant portal | Opus | Use the portal as an applicant, also on a phone | An applicant sees only their own loans |
| T20 | Complaints | Sonnet | | A complaint goes to the Loan Support queue |
| T21 | Officer screens | Sonnet | Drag a card on the board | A blocked move shows the message and the card goes back |
| T22 | Reports and dashboard | Sonnet | Open the dashboard as the North manager | Report totals match the org |
| T23 | AI features | Sonnet | Turn on Agentforce in Setup | The summary can be edited before it is saved |
| T24 | Full test and fresh install | Opus | Give a second, empty org for the install | UAT-01 to UAT-12 all pass |

T19, T21 and T24 are too big for one session. Build them in parts, with `/clear` before each part:

```
/loan-task build T19, only the site and registration
/loan-task build T19, only the 4-step application wizard
/loan-task build T19, only the other pages, sharing sets and guarantor access
/loan-task build T21, only loanKanban
/loan-task build T21, only emiScheduleTable and applicant search
/loan-task build T21, only the record pages, home page, utility bar and quick actions
/loan-task build T24, only the GitHub Actions checks and scripts/setup.sh
/loan-task build T24, only the bulk load and the UAT scenarios
/loan-task build T24, only the final documentation
```

## Part 3: When something goes wrong

A deployment or test fails:

```
The last step failed. Find the root cause, show me the actual error, make the smallest fix and run the same check again. When you are done, stop.
```

Claude went in the wrong direction: press Escape twice and go back to the point before it happened. Correcting it in a new message keeps the wrong attempt in the conversation.

A task is too long for one session:

```
/compact Keep the task ID, the files changed, the failing checks with their errors, and my decisions.
```

You come back another day:

```
Read only the Status table in Requirements/build-tasks.md and the last 5 Git commits. Tell me which task is next and whether anything is unfinished. Do not start it.
```

## Using fewer tokens

Claude reads the whole conversation again with every message, so a long conversation costs more than a long prompt. In order of effect:

1. **One task per session.** Type `/clear` before each task. The files, the status table and Git carry what the next task needs.
2. **Read a section, not a file.** The BRD is about 33,000 tokens and `build-tasks.md` about 5,000. One task section is about 200. These are estimates, at four characters per token.
3. **Keep command output short.** A deployment result lists every component. The skill saves it to a file and shows only the failures.
4. **Match the model to the task.** Use Sonnet for fields, flows and reports, and Opus for linked Apex rules. Change it right after `/clear`, not halfway through a task.
5. **Lower the effort for simple tasks** with `/effort`, and raise it when a problem is hard.
6. **Turn off connections you do not need.** In `/mcp`, disable the ones this project does not use, such as Gmail and Indeed.
7. **Keep `CLAUDE.md` short.** It is sent with every message. Put instructions for one kind of work in a skill.
8. **Name the file or the task** in your prompt. "Fix the EMI" makes Claude search; "fix the formula in `EMI_Amount__c`" does not.
9. **Send one complete message** instead of several short ones.

To see where the tokens go, type `/context` for this conversation and `/usage` for your total.

Do not save tokens by skipping the check prompts. A defect found three tasks later costs far more to fix.
