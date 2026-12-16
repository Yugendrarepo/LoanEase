# Build tasks: LoanEase

The remaining work from the BRD, split into small tasks. Each task is built, checked and fixed before the next one starts.

To run one, say: **"Do task T01 from Requirements/build-tasks.md."**

The starting point is the project on 2026-12-15: the no-code foundation is built, there is no Apex or LWC yet, and the last test run had 42 passes and 20 failures (`QA/test-scenarios.md`).

- IDs such as BR-12, FR-08, US-08 and UAT-05 come from the LoanEase BRD v1.0.
- IDs such as C02 and G08, and the defect numbers, come from `QA/test-scenarios.md`.
- `specs.md` is still empty. Until it is filled in, take exact names from `force-app/main/default/` and the BRD. If a name is in neither, ask.

## Rules for every task

These apply to all tasks, so they are not repeated below.

**Limits**

- Build only what the task lists. If something else needs fixing, mention it and leave it alone.
- Show the brief from `CLAUDE.md` before changing anything.
- Work in local files first. Deploy only after a check-only run passes and the user says yes.
- Ask before activating automation, deleting anything or changing existing records.
- Approval requests are approved or rejected by the user, logged in as the approver.
- New Apex and LWC come with tests. Triggers are tested with 200 records.

**Stop**

- When the task is done, stop. Do not start or suggest the next task.
- If a question marked "Needs" is still open, stop and ask before building.

**Check**

- Check by reading the files again, querying the org or running the tests, not from memory.
- Reply with one line per check: ✅ or ❌ and one short reason.
- If something could not be checked, mark it ❌ and say why.

**Fix and check again**

1. For any ❌, show the actual error and find the cause.
2. Make the smallest fix.
3. Run every check in the task again, not only the one that failed.
4. If the same check fails three times, stop and explain what was tried.
5. Record the results in `QA/test-scenarios.md`, and update the status table below.

## Questions to answer first

Answered by the user on 2026-12-15: Q1, Q3, Q4, Q5, Q7 and Q8, all as suggested. Q2: there were only two free Salesforce licences, so six demo users were created and the other four have Platform licences (see the documentation). **Still open: Q6 and Q9.**

| ID | Question | Suggested answer | Needed for |
|---|---|---|---|
| Q1 | PAN, income and date of birth are required fields, so Salesforce cannot hide them from Support Agents. How should they be hidden? | Make them not required on the field, and require them with a validation rule | T03 |
| Q2 | Are there enough Salesforce licences for an Officer, two Branch Managers, a Credit Head, Operations and Support? | Check the org first. If not, share one user between roles and record it | T04 |
| Q3 | Self-employed people can apply, but every product asks for salary slips. Which document do they upload? | Last 2 years' tax returns | T10 |
| Q4 | Does leaving On Hold happen automatically on upload (BP-03, UAT-06), or does the officer do it (status table)? | Automatically, once every missing document is uploaded | T10 |
| Q5 | Must the PAN KYC check pass before Credit Check? The stage table says yes; US-13 only mentions documents | Yes, require both | T10, T11 |
| Q6 | Does "retries up to 3 times" mean 3 calls in total, or 1 call and 3 retries? | 1 call and 3 retries | T12 |
| Q7 | When an approver rejects, the email goes out before the officer writes the real reason. When should it be sent? | After the officer saves the reason | T09, T13 |
| Q8 | The BRD says a flow and a trigger never update the same field, but `Status__c` needs both. Is that allowed? | Yes, if each status change has only one owner | T10, T14 |
| Q9 | Can a guarantor with a Customer Community licence be given access through Apex sharing? | Not confirmed. Check the Salesforce documentation before building | T19 |

Already settled by what is built: FOIR above 50% blocks submission and does not reject; FOIR uses only this loan's EMI; a PAN starting with Z scores 550; Applicant is a lookup on the application (D-01).

## Already built and passing

No task is needed for these. T24 tests them again.

| Rule | Tests |
|---|---|
| BR-02 minimum income | A06, A07 |
| BR-07 home loan up to 80% of property value | H01, H02, H03 |
| BR-11 risk category | C05 |
| BR-22 amount and tenure locked after approval | G10, G11 |

## Status

| Task | What | Status |
|---|---|---|
| T01 | EMI and age formulas | Done 2026-12-15 |
| T02 | Status and rejection rules | Done 2026-12-15 |
| T03 | Support Agent access | Done 2026-12-15 |
| T04 | Users and approval process | Done 2026-12-15, except the user still has to test approve and reject |
| T05 | Apex foundation | Not started |
| T06 | Applicant rules | Admin part done 2026-12-15 (duplicate rule, change events on). Apex part not started |
| T07 | Application rules | Not started |
| T08 | EMI calculator | Not started |
| T09 | Emails | Done 2026-12-15, except the user still has to check a delivered email |
| T10 | Documents | Admin part done 2026-12-15. Upload component not started |
| T11 | KYC check | Not started |
| T12 | Credit check | Not started |
| T13 | After approval | Admin part done 2026-12-15. Live toast (LWC) not started |
| T14 | Disbursement and EMI schedule | Not started |
| T15 | Payments and closure | Not started |
| T16 | Nightly and daily jobs | Admin part done 2026-12-15 (reminder and missing documents). Nightly overdue job (Apex) not started |
| T17 | Withdrawal | Done 2026-12-15 for internal users. Portal part is in T19 |
| T18 | Partner API | Not started |
| T19 | Applicant portal | Not started |
| T20 | Complaints | Admin part done 2026-12-15. Portal part is in T19 |
| T21 | Officer screens | Admin part done 2026-12-15 (pages, Support console, Record Payment). LWC parts not started |
| T22 | Reports and dashboard | Done 2026-12-15. Three dashboard copies were added for the Monday email, because Salesforce cannot email a dashboard that runs as the logged-in user. Each manager still has to subscribe |
| T23 | AI features | Not started |
| T24 | Full test and fresh install | Not started |

## Part A: fix what is built

### T01 EMI and age formulas

- **Goal:** every loan shows the right EMI, and applicants are accepted from their 21st birthday.
- **Read first:** defects 1 and 6; BR-01, BR-12, BR-30; FR-03, FR-21; US-03, US-21
- **Do:** correct the formulas in `EMI_Amount__c` and `Age__c`.
- **Limits:** only these two formulas. Do not change `VR_FOIR_Limit` or `VR_Age_Limit`.
- **Check:**
  - [ ] C02: 5 lakh at 12.5% for 36 months gives 16,727
  - [ ] 5 lakh at 12% for 36 months gives 16,607 (BRD worked example)
  - [ ] C03: FOIR on that 12.5% loan is 27.88%
  - [ ] A04: an applicant turning 21 today is accepted; A02, A03 and A05 still pass
  - [ ] L01, G06, G07 and S01 pass

### T02 Status and rejection rules

- **Goal:** nobody can skip a step, approve by hand or reject without a reason.
- **Read first:** defects 2 to 5; BR-10, BR-21; FR-20; the BRD status transition table
- **Do:** correct `VR_Rejection_Reason` and `VR_Status_Transition`, block Pending Approval without a score, and make a low score saved with the move to Credit Check end in Rejected.
- **Limits:** do not change the approval steps or the list of allowed status changes. Finish before T04, because approval steps cannot be added or removed after activation.
- **Check:**
  - [ ] G08: rejecting without a reason is blocked; G09 still passes
  - [ ] G12: creating an application that is already Approved is blocked
  - [ ] A Loan Officer cannot change the status to Approved by hand
  - [ ] G05: Pending Approval without a credit score is blocked
  - [ ] G04: a low score saved with the status change ends as Rejected; G02 and G03 still pass
  - [ ] L01, L02 and S01 pass

### T03 Support Agent access

- **Goal:** Support Agents see only what they need to handle a complaint.
- **Read first:** defect 7; BR-42; the BRD access matrix
- **Needs:** Q1
- **Do:** hide PAN, income and date of birth, add the restriction rule on Loan Account, and set the "has open case" flag that the rule uses.
- **Limits:** only Support Agent access. Other roles keep what they have.
- **Check:**
  - [ ] Logged in as a Support Agent: PAN, income, date of birth and score are not visible
  - [ ] The agent sees a loan account with an open case, and not one without
  - [ ] V11: the flag turns on with an open case, and off when it closes
  - [ ] A01, A06 and A08 still pass, so the fields are still required

### T04 Users and approval process

- **Goal:** loans go to the right approver by amount.
- **Read first:** BR-20, BR-23; FR-22, FR-23; US-22; `docs/LoanEase-Admin-Setup.pdf`, section 7
- **Needs:** Q2, and T02 finished
- **Do:** create the demo users with roles, managers and permission sets, then activate the approval process.
- **Limits:** ask before activating. The user makes every approval decision.
- **Check:**
  - [ ] Q01: an application can be submitted
  - [ ] 8 lakh needs only the Branch Manager
  - [ ] UAT-02: 12 lakh needs the Branch Manager, then the Credit Head
  - [ ] The record is locked while pending, and only the submitter can recall it

## Part B: application and credit

### T05 Apex foundation

- **Goal:** all later Apex follows one structure.
- **Read first:** NFR-01, NFR-03, NFR-04; BRD "Automation guardrails"; Admin Setup PDF, section 5
- **Do:** a trigger handler base class that reads `Trigger_Setting__mdt`, and `TestDataFactory`.
- **Limits:** no business rules yet.
- **Check:**
  - [ ] Turning a trigger's setting off stops its logic
  - [ ] The same record is not processed twice in one save
  - [ ] All tests pass

### T06 Applicant rules

- **Goal:** one applicant per PAN, with changes passed to other systems.
- **Read first:** BR-03; FR-02, FR-04; US-02, US-04; INT-07
- **Do:** `ApplicantTrigger` to store PAN in upper case, the duplicate rule, and Change Data Capture (events sent when a record changes) with its sync log.
- **Limits:** the registration page is in T19.
- **Check:**
  - [ ] abcde1234f is stored as ABCDE1234F
  - [ ] A second applicant with the same PAN is blocked, in either case
  - [ ] Changing income writes a sync log row
  - [ ] 200 applicants save in one go

### T07 Application rules

- **Goal:** every application gets the right rate, limits and officer.
- **Read first:** BR-04 to BR-06, BR-09; FR-06, FR-08, FR-09; US-06, US-08, US-09; N3
- **Do:** `LoanApplicationTrigger` and `LoanApplicationService`.
- **Limits:** read rates and limits from settings, never from code. The credit check call is in T12.
- **Check:**
  - [ ] C07: the rate is copied when nobody enters one
  - [ ] X02: an amount or tenure outside the limits is blocked
  - [ ] X01, UAT-05: a second open Personal application is blocked; a Car application saves
  - [ ] Two duplicates inside the same 200-record load are caught
  - [ ] X03: with officers at 3 and 1 open applications, the new one goes to the second, who is notified

### T08 EMI calculator

- **Goal:** the EMI and its split between interest and principal are always right.
- **Read first:** BR-30, BR-31, BR-33; FR-07; US-07
- **Do:** `EmiCalculator` (Apex) and the `emiCalculator` component.
- **Limits:** calculation only. EMI records are created in T14.
- **Check:**
  - [ ] 5 lakh at 12% for 36 months gives 16,607; the first EMI is 5,000 interest and 11,607 principal
  - [ ] The principal parts add up to exactly 5,00,000
  - [ ] Apex, the component and `EMI_Amount__c` give the same EMI
  - [ ] Moving a slider updates the EMI without a server call
  - [ ] Apex and Jest tests pass

### T09 Emails

- **Goal:** applicants are told about each change that matters to them.
- **Read first:** BRD "Notifications and communications"
- **Needs:** Q7
- **Do:** the eight templates and the `Send_Status_Email` subflow, then connect N2 (received), N7, N9 and N12 (decisions).
- **Limits:** send only to test addresses. Emails for features not built yet are connected in their own tasks.
- **Check:**
  - [ ] All eight templates exist, with no wording written into flows
  - [ ] Submitting an application sends one Application Received email
  - [ ] Approval and rejection each send one email, and the rejection shows the reason
  - [ ] No email contains PAN, income or score

### T10 Documents

- **Goal:** an application moves on by itself when its documents are complete.
- **Read first:** BP-03; BR-08; FR-12, FR-13, FR-15; US-12, US-13, US-15
- **Needs:** Q3, Q4, Q5, Q8
- **Do:** the `documentUploader` component, and the flows `Document_Verification_Complete` and `Missing_Documents_Hold`.
- **Limits:** the KYC call is in T11.
- **Check:**
  - [ ] A Home application lists PAN, Aadhaar, salary slips and property papers
  - [ ] D04: the last verified document ticks Documents Verified
  - [ ] Three of four verified does not move the application
  - [ ] UAT-06: after 7 days without documents it goes On Hold and one email is sent; uploading brings it back
  - [ ] A rejected document sends an email with its name and the reason

### T11 KYC check

- **Goal:** the officer confirms a PAN from the applicant page.
- **Read first:** FR-14; US-14; INT-02
- **Needs:** Q5, and the mock KYC service
- **Do:** the `KYC_NC` Named Credential (stored address and login for an outside service), the External Service and the `Verify_PAN` flow.
- **Limits:** mock service only. No address or password in code.
- **Check:**
  - [ ] A valid PAN shows Valid and the name match result
  - [ ] A failed name match keeps the application in Document Verification
  - [ ] A service error shows a friendly message and is logged with PAN masked

### T12 Credit check

- **Goal:** the score arrives without anyone asking for it, and failures are never silent.
- **Read first:** BP-04; BR-10, BR-13, BR-14; FR-16 to FR-19; US-16 to US-20; INT-01
- **Needs:** Q6, T09, and the mock bureau
- **Do:** `Credit_Bureau_NC`, `CreditCheckQueueable`, `IntegrationLogger` and the `creditScoreCard` component.
- **Limits:** no credit pull without consent. No call from inside the trigger.
- **Check:**
  - [ ] Moving to Credit Check creates one Credit Check record and fills the score
  - [ ] UAT-03: PAN ZABCD1234E scores 550, is rejected with a reason and one email is sent
  - [ ] UAT-04: FOIR above 50% is blocked (income 30,000; 5 lakh Personal, 36 months)
  - [ ] UAT-07: a failing bureau is retried as agreed in Q6, the officer is notified, and Re-run works afterwards
  - [ ] Every call writes one log row, with only the last 4 characters of PAN

## Part C: approval to closure

### T13 After approval

- **Goal:** Operations and the officer know at once when a loan is approved.
- **Read first:** FR-24, FR-25; US-23, US-24; N10, N11; INT-06
- **Needs:** T04, Q7
- **Do:** the flows `Publish_Loan_Approved` and `Loan_Approved_Subscriber`, and the `loanEventListener` component.
- **Limits:** do not change the approval process.
- **Check:**
  - [ ] Final approval publishes one event; approval at step 1 of 2 publishes none
  - [ ] Operations gets one disbursement task
  - [ ] The officer sees a pop-up with the application number, on any page
  - [ ] An audit record is written

### T14 Disbursement and EMI schedule

- **Goal:** disbursing a loan creates its account and full schedule.
- **Read first:** BP-06; BR-31 to BR-33; FR-27; US-26; D-02
- **Needs:** Q8, T08
- **Do:** Loan Account creation and `EmiScheduleBatch`.
- **Limits:** no real money movement.
- **Check:**
  - [ ] 5 lakh for 36 months disbursed on 10 January creates 1 account and 36 EMIs, the first due on 10 February
  - [ ] The principal parts add up to exactly 5,00,000
  - [ ] Disbursed on 31 January, the next EMI is due on the last day of February
  - [ ] Only an Approved application can be disbursed, and only once (V03)

### T15 Payments and closure

- **Goal:** balances are always right, and a fully paid loan closes itself.
- **Read first:** BP-07, BP-09; BR-35, BR-38, BR-39; FR-30; US-28
- **Do:** `PaymentTrigger`.
- **Limits:** no penalties or prepayment charges; they are out of scope.
- **Check:**
  - [ ] V08: a full payment marks the EMI Paid and lowers the principal
  - [ ] A part payment leaves the EMI unpaid; the rest completes it
  - [ ] Deleting a payment restores the EMI and the principal
  - [ ] UAT-09: paying every EMI closes the loan and the application, and sends one email
  - [ ] 200 payments save in one go

### T16 Nightly and daily jobs

- **Goal:** overdue EMIs, reminders and new rates are handled without anyone starting them.
- **Read first:** BP-08; BR-34, BR-36, BR-37; FR-28, FR-29, FR-31; US-27, US-29; INT-03
- **Do:** `NightlyJobsScheduler`, `OverdueEmiBatch`, `InterestRateSyncQueueable`, `Rates_NC` and the `EMI_Due_Reminder` flow.
- **Limits:** ask before scheduling anything in the org.
- **Check:**
  - [ ] UAT-10: an unpaid EMI due yesterday becomes Overdue, and Operations gets the count and total
  - [ ] An EMI due today stays Due
  - [ ] A reminder goes out 3 days before the due date, once
  - [ ] A new rate changes new applications only; running loans keep theirs
  - [ ] If the rates service fails, the old rates stay and the failure is logged

### T17 Withdrawal

- **Goal:** an applicant can change their mind before approval.
- **Read first:** FR-11; US-11
- **Do:** the `Withdraw_Application` screen flow.
- **Limits:** nothing after approval can be withdrawn.
- **Check:**
  - [ ] Withdrawing works from every status before Approved, including while approval is pending
  - [ ] The action is hidden from Approved onwards
  - [ ] Nothing else runs on a withdrawn application

## Part D: screens, partners and service

### T18 Partner API

- **Goal:** partner apps can submit and track applications.
- **Read first:** FR-10; US-10; INT-05
- **Do:** `LoanApplicationRestResource` and a Postman collection.
- **Limits:** same rules as the screens. No tokens or passwords in files.
- **Check:**
  - [ ] UAT-08: valid returns 201, invalid 400, duplicate 409 and an unknown number 404
  - [ ] GET returns the status of an existing application
  - [ ] A call without a valid login is refused

### T19 Applicant portal

- **Goal:** applicants register, apply and follow their loan online.
- **Read first:** BP-01, BP-02; FR-01, FR-05; US-01, US-05; BRD "Applicant portal"
- **Needs:** Q9, T07, T08, T10, T17
- **Do:** the Experience Cloud site (customer website), registration, the 4-step wizard, the other portal pages, sharing sets and guarantor access.
- **Limits:** guests see only products and headline rates. Use 2 or 3 portal users.
- **Check:**
  - [ ] Registration creates a linked Contact, User and Applicant, and sends a welcome email
  - [ ] A registered PAN shows "This PAN is already registered. Please sign in."
  - [ ] The wizard stops at a blank required field, and Back keeps the entries
  - [ ] An applicant sees only their own records; a guarantor sees only the loan they back
  - [ ] Every page works at phone width

### T20 Complaints

- **Goal:** every complaint reaches the support team and is escalated if it waits.
- **Read first:** BP-10; BR-40, BR-41; FR-32; US-30
- **Needs:** T03
- **Do:** the Case assignment, auto-response and escalation rules.
- **Limits:** SLA milestones, Omni-Channel and surveys are optional scope.
- **Check:**
  - [ ] V10: a complaint goes to the Loan Support queue
  - [ ] The applicant gets one reply with the case number
  - [ ] UAT-11: after 24 hours it escalates to the Branch Manager

### T21 Officer screens

- **Goal:** an officer can do the whole job from one page.
- **Read first:** FR-26; US-25; BRD "Internal Lightning app"; NFR-02, NFR-05
- **Do:** `loanKanban`, `emiScheduleTable`, applicant search, record pages, home page, utility bar and quick actions.
- **Limits:** no new business rules. The screens use the ones already built.
- **Check:**
  - [ ] Dragging a card to an allowed status saves it
  - [ ] A blocked move shows the message and the card goes back
  - [ ] Overdue EMIs show a text badge, not only a colour
  - [ ] The application page loads in under 3 seconds

### T22 Reports and dashboard

- **Goal:** each manager sees their own team's pipeline, risk and overdue loans.
- **Read first:** BRD "Reporting and analytics"; FR-33; US-31
- **Do:** 7 reports, 1 custom report type and the manager dashboard with its 6 components.
- **Limits:** use the BRD's KPI definitions as written.
- **Check:**
  - [ ] All 7 reports open, and their totals match a query of the org
  - [ ] The North manager does not see South data
  - [ ] The dashboard has all 6 components

### T23 AI features

- **Goal:** AI saves the officer reading time and never decides.
- **Read first:** BRD "Agentforce and AI"; FR-34; US-32
- **Needs:** Agentforce turned on in the org
- **Do:** 3 prompt templates and the LoanEase Assistant with its 3 topics.
- **Limits:** the assistant cannot approve, reject, disburse or change amounts. PAN and Aadhaar are never sent to it.
- **Check:**
  - [ ] UAT-12: the summary can be edited before saving, and the assistant answers on status and EMI
  - [ ] A Support Agent asking for a PAN is refused
  - [ ] Each template is tested with a strong, a borderline and a low-score case
  - [ ] Output is labelled "AI-generated, review before use"

## Part E: finish

### T24 Full test and fresh install

- **Goal:** proof that LoanEase works from start to finish and can be installed again.
- **Read first:** BRD "Testing, UAT and release"; NFR-01 to NFR-11; INT-08
- **Do:** GitHub Actions checks, `scripts/setup.sh`, the 1,000-applicant bulk load, all UAT scenarios and the final documentation.
- **Limits:** fix defects only, no new features. Ask before deleting the bulk data.
- **Check:**
  - [ ] UAT-01 to UAT-12 all pass, each run as the right user
  - [ ] Every scenario in `QA/test-scenarios.md` passes
  - [ ] Apex coverage is at least 85% overall and 75% per class, and all Jest tests pass
  - [ ] Code Analyzer shows no high-severity issues
  - [ ] One command installs everything in a second org
  - [ ] The documentation matches what is built

## Not planned

Only if the user asks: INT-04 and INT-09 (stretch), and OPT-01 to OPT-08 (optional scope).
