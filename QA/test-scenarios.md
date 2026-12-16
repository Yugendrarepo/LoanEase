# Test scenarios: LoanEase

Cover normal use, values at the limits, input that should be blocked, and a user with limited access.

## Scenarios

Three scripts cover these scenarios. Each uses made-up data and rolls everything back:

- `scripts/apex/admin-rollback-tests.apex`: rules, calculations, approval and complaints
- `scripts/apex/flow-rollback-tests.apex`: documents, reminders and withdrawal
- `scripts/apex/status-rollback-tests.apex`: every status change in one bulk save

What each role can see and do, approval routing, the approval event and the report totals are tested by `QA/role-tests/`. Its README says how to run it.

Not covered by a script: a real approve or reject decision, a delivered email, the timed runs, the 24-hour complaint escalation and how the pages look. See "Checks to do by hand".

| ID | Scenario | Steps | Expected result |
|---|---|---|---|
| A01 | Valid applicant, age 35, income 60,000 | Create an applicant | As described in the scenario |
| A02 | Age 20 is blocked (BR-01) | Create an applicant | As described in the scenario |
| A03 | Age 61 is blocked (BR-01) | Create an applicant | As described in the scenario |
| A04 | Applicant whose 21st birthday is today is accepted (BR-01) | Create an applicant | As described in the scenario |
| A05 | Age exactly 60 is accepted (BR-01) | Create an applicant | As described in the scenario |
| A06 | Income 14,999 is blocked (BR-02) | Create an applicant | As described in the scenario |
| A07 | Income exactly 15,000 is accepted (BR-02) | Create an applicant | As described in the scenario |
| A08 | PAN ABC123 is blocked (BR-03) | Create an applicant | As described in the scenario |
| A09 | Duplicate PAN is blocked (BR-03) | Create an applicant | As described in the scenario |
| A10 | Same PAN in lower case is blocked as duplicate (BR-03) | Create an applicant | As described in the scenario |
| A11 | No credit consent is blocked | Create an applicant | As described in the scenario |
| P01 | Product with maximum amount below minimum is blocked | Create a product | As described in the scenario |
| P02 | Product with maximum tenure below minimum is blocked | Create a product | As described in the scenario |
| C01 | Personal loan of 5 lakh for 36 months is created | Create an application and read the calculated fields | As described in the scenario |
| C02 | EMI calculation (BR-30) | Create an application and read the calculated fields | As described in the scenario |
| C03 | FOIR calculation (BR-12) | Create an application and read the calculated fields | As described in the scenario |
| C04 | A new application counts as open | Create an application and read the calculated fields | As described in the scenario |
| C05 | Risk category at 750, 749, 650 and 649 (BR-11) | Create an application and read the calculated fields | As described in the scenario |
| C06 | Turnaround time of 4 days | Create an application and read the calculated fields | As described in the scenario |
| C07 | EMI is right when nobody enters a rate (needs rate copy, BR-05/06) | Create an application and read the calculated fields | As described in the scenario |
| H01 | Home loan without property value is blocked | Create a Home application | As described in the scenario |
| H02 | Home loan at exactly 80% of property value is accepted (BR-07) | Create a Home application | As described in the scenario |
| H03 | Home loan above 80% is blocked (BR-07) | Create a Home application | As described in the scenario |
| F01 | Exactly 10 lakh does not need the Credit Head | Save an application and read the flag | As described in the scenario |
| F02 | Above 10 lakh needs the Credit Head | Save an application and read the flag | As described in the scenario |
| L01 | Application at 12.5% goes from Draft to Closed | Change the status step by step | As described in the scenario |
| L02 | Application at 0% goes from Draft to Closed | Change the status step by step | As described in the scenario |
| G01 | Credit Check without verified documents is blocked | Change or create an application | As described in the scenario |
| G02 | Score 599 is rejected automatically with a reason (BR-10) | Change or create an application | As described in the scenario |
| G03 | Score exactly 600 is not rejected (BR-10) | Change or create an application | As described in the scenario |
| G04 | Low score saved together with the move to Credit Check is rejected (BR-10) | Change or create an application | As described in the scenario |
| G05 | Moving to Pending Approval with no credit score is blocked | Change or create an application | As described in the scenario |
| G06 | FOIR of exactly 50% can go to Pending Approval (BR-12) | Change or create an application | As described in the scenario |
| G07 | FOIR above 50% is blocked with the right message (BR-12) | Change or create an application | As described in the scenario |
| G07b | FOIR above 50% is blocked on a 0% loan, where the EMI formula works (BR-12) | Change or create an application | As described in the scenario |
| G08 | Rejecting without a reason is blocked (BR-21) | Change or create an application | As described in the scenario |
| G09 | Rejecting with a reason is accepted (BR-21) | Change or create an application | As described in the scenario |
| G10 | Changing the amount after approval is blocked (BR-22) | Change or create an application | As described in the scenario |
| G11 | Changing the tenure after approval is blocked (BR-22) | Change or create an application | As described in the scenario |
| G12 | Creating an application that is already Approved is blocked | Change or create an application | As described in the scenario |
| S01 | All 132 possible status changes, in one bulk save | Change the status | As described in the scenario |
| D01 | Rejecting a document without a comment is blocked | Add documents or a guarantor | As described in the scenario |
| D02 | Rejecting a document with a comment is accepted | Add documents or a guarantor | As described in the scenario |
| D03 | Guarantor can be linked to an application | Add documents or a guarantor | As described in the scenario |
| D04 | Documents Verified is ticked when all required documents are verified (BR-08) | Add documents or a guarantor | As described in the scenario |
| V01 | Loan account is created | Add an account, EMI, payment or case | As described in the scenario |
| V02 | Total Active Loans counts 1 active and ignores 1 closed | Add an account, EMI, payment or case | As described in the scenario |
| V03 | Second loan account for the same application is blocked (D-02) | Add an account, EMI, payment or case | As described in the scenario |
| V04 | Overdue badge appears on an overdue EMI | Add an account, EMI, payment or case | As described in the scenario |
| V05 | Valid UPI payment is accepted | Add an account, EMI, payment or case | As described in the scenario |
| V06 | Payment of 0 is blocked | Add an account, EMI, payment or case | As described in the scenario |
| V07 | Payment dated tomorrow is blocked | Add an account, EMI, payment or case | As described in the scenario |
| V08 | EMI becomes Paid after full payment (BR-35) | Add an account, EMI, payment or case | As described in the scenario |
| V09 | Loan complaint case is created | Add an account, EMI, payment or case | As described in the scenario |
| V10 | Complaint goes to the Loan Support queue (BR-40) | Add an account, EMI, payment or case | As described in the scenario |
| V11 | Loan account is flagged when a case is open | Add an account, EMI, payment or case | As described in the scenario |
| X01 | Second open application for the same product is blocked (BR-04) | Create an application | As described in the scenario |
| X02 | Amount above the product maximum is blocked (BR-05) | Create an application | As described in the scenario |
| X03 | Officer is assigned automatically (BR-09) | Create an application | As described in the scenario |
| Q01 | Application can be submitted for approval (BR-20) | Submit for approval | As described in the scenario |
| M01 | All 11 setting records are in the org | Compare setting records | As described in the scenario |
| M02 | Products match their settings | Compare setting records | As described in the scenario |
| A12 | Applicant without a PAN is blocked | Run the admin script | As described in the scenario |
| A13 | Applicant without an income is blocked | Run the admin script | As described in the scenario |
| A14 | Applicant without a date of birth is blocked | Run the admin script | As described in the scenario |
| C08 | BRD worked example: 5 lakh at 12% for 36 months (BR-30) | Run the admin script | As described in the scenario |
| G13 | Submitted and approved dates are filled in | Run the admin script | As described in the scenario |
| V12 | The flag turns off when the case is closed | Run the admin script | As described in the scenario |
| W01 | No flow failed during these tests | Run the admin script | As described in the scenario |
| D05 | On Hold stays while a document is missing | Run the flow script | As described in the scenario |
| D06 | Uploading the last missing document ends the hold (UAT-06) | Run the flow script | As described in the scenario |
| D07 | Two of three verified does not move the application | Run the flow script | As described in the scenario |
| D08 | The last verified document moves the application to Credit Check (US-13) | Run the flow script | As described in the scenario |
| D09 | Verified documents without a valid PAN check do not move the application (Q5) | Run the flow script | As described in the scenario |
| D10 | Moving to Credit Check by hand without a valid PAN check is blocked (Q5) | Run the flow script | As described in the scenario |
| D11 | The application moves when the PAN check becomes valid (Q5) | Run the flow script | As described in the scenario |
| D12 | Self-employed: salary slips are not enough (Q3) | Run the flow script | As described in the scenario |
| D13 | Self-employed: tax returns complete the list (Q3) | Run the flow script | As described in the scenario |
| D14 | Documents are overdue after 7 days, not after 6 (FR-15) | Run the flow script | As described in the scenario |
| V13 | Only the EMI due in exactly 3 days gets a reminder (BR-36) | Run the flow script | As described in the scenario |
| W01 (flow script) | No flow failed during these tests | Run the flow script | As described in the scenario |
| W02 | No flow failed during these tests | Run the status script | As described in the scenario |

## Results

Run in the LoanEase org on 2026-12-15, after the admin work was deployed: 77 passed, 5 failed. All 5 failures need Apex. Before the admin work, 42 passed and 20 failed.

| ID | Date | Pass or fail | Notes |
|---|---|---|---|
| A01 | 2026-12-15 | Pass | saved |
| A02 | 2026-12-15 | Pass | Applicant age must be between 21 and 60 years. |
| A03 | 2026-12-15 | Pass | Applicant age must be between 21 and 60 years. |
| A04 | 2026-12-15 | Pass | saved |
| A05 | 2026-12-15 | Pass | saved |
| A06 | 2026-12-15 | Pass | Monthly income must be at least Rs 15,000. |
| A07 | 2026-12-15 | Pass | saved |
| A08 | 2026-12-15 | Pass | PAN must match the format AAAAA9999A. |
| A09 | 2026-12-15 | Pass | This PAN is already registered. Please sign in. |
| A10 | 2026-12-15 | Pass | This PAN is already registered. Please sign in. |
| A11 | 2026-12-15 | Pass | Consent for credit checks is required. |
| A12 | 2026-12-15 | Pass | Enter the PAN, monthly income and date of birth. |
| A13 | 2026-12-15 | Pass | Enter the PAN, monthly income and date of birth. |
| A14 | 2026-12-15 | Pass | Enter the PAN, monthly income and date of birth. |
| P01 | 2026-12-15 | Pass | Maximum amount must not be below the minimum amount. |
| P02 | 2026-12-15 | Pass | Maximum tenure must not be below the minimum tenure. |
| C01 | 2026-12-15 | Pass | saved |
| C02 | 2026-12-15 | Pass | org 16727, expected 16727 |
| C08 | 2026-12-15 | Pass | org 16607, expected 16607 |
| C03 | 2026-12-15 | Pass | org 27.88%, expected 27.88% |
| C04 | 2026-12-15 | Pass | Is_Open = true |
| C05 | 2026-12-15 | Pass | 750=Low 749=Medium 650=Medium 649=High  |
| C06 | 2026-12-15 | Pass | TAT = 4.0 |
| C07 | 2026-12-15 | **Fail** | Needs Apex (T07). org 13889, expected 16727 |
| H01 | 2026-12-15 | Pass | Property value is required for Home loans. |
| H02 | 2026-12-15 | Pass | saved |
| H03 | 2026-12-15 | Pass | Home loan amount cannot exceed 80% of the property value. |
| F01 | 2026-12-15 | Pass | flag = false |
| F02 | 2026-12-15 | Pass | flag = true |
| L01 | 2026-12-15 | Pass | Draft > Submitted > Document Verification > Credit Check > Pending Approval > Approved > Disbursed > Active > Closed |
| L02 | 2026-12-15 | Pass | Draft > Submitted > Document Verification > Credit Check > Pending Approval > Approved > Disbursed > Active > Closed |
| G01 | 2026-12-15 | Pass | All required documents must be verified before the credit check. |
| G02 | 2026-12-15 | Pass | Rejected, reason: Credit score below minimum |
| G03 | 2026-12-15 | Pass | Credit Check |
| G04 | 2026-12-15 | Pass | save: saved, status: Rejected |
| G05 | 2026-12-15 | Pass | A credit score of 600 or more is needed before approval. Run the credit check first. |
| G06 | 2026-12-15 | Pass | saved |
| G07 | 2026-12-15 | Pass | FOIR is above 50%. This application cannot be submitted for approval. |
| G07b | 2026-12-15 | Pass | FOIR is above 50%. This application cannot be submitted for approval. |
| G08 | 2026-12-15 | Pass | A rejection reason is required. |
| G09 | 2026-12-15 | Pass | saved |
| G10 | 2026-12-15 | Pass | Amount and tenure cannot change after approval. Create a new application. |
| G11 | 2026-12-15 | Pass | Amount and tenure cannot change after approval. Create a new application. |
| G12 | 2026-12-15 | Pass | This status change is not allowed. Check the lifecycle transitions. |
| G13 | 2026-12-15 | Pass | submitted 2026-12-15 11:53:42, approved 2026-12-15 11:53:43 |
| D01 | 2026-12-15 | Pass | Add a comment explaining why the document was rejected. |
| D02 | 2026-12-15 | Pass | saved |
| D03 | 2026-12-15 | Pass | saved |
| D04 | 2026-12-15 | Pass | Documents_Verified = true |
| V01 | 2026-12-15 | Pass | saved |
| V02 | 2026-12-15 | Pass | count = 1 |
| V03 | 2026-12-15 | Pass | duplicate value found: Application_Unique_Key__c duplicates value on record with id: (record) |
| V04 | 2026-12-15 | Pass | badge shown |
| V05 | 2026-12-15 | Pass | saved |
| V06 | 2026-12-15 | Pass | Payment amount must be greater than zero. |
| V07 | 2026-12-15 | Pass | Payment date cannot be in the future. |
| V08 | 2026-12-15 | **Fail** | Needs Apex (T15). status = Overdue |
| V09 | 2026-12-15 | Pass | saved |
| V10 | 2026-12-15 | Pass | owner = Loan Support |
| V11 | 2026-12-15 | Pass | Has_Open_Case = true |
| V12 | 2026-12-15 | Pass | Has_Open_Case = false |
| X01 | 2026-12-15 | **Fail** | Needs Apex (T07). NOT BLOCKED, record saved |
| X02 | 2026-12-15 | **Fail** | Needs Apex (T07). NOT BLOCKED, record saved |
| X03 | 2026-12-15 | **Fail** | Needs Apex (T07). no officer assigned |
| Q01 | 2026-12-15 | Pass | submitted |
| M01 | 2026-12-15 | Pass | 3 product, 3 integration, 5 trigger |
| M02 | 2026-12-15 | Pass | all match |
| W01 | 2026-12-15 | Pass | none (emails over the daily limit: 13) |
| D05 | 2026-12-15 | Pass | On Hold |
| D06 | 2026-12-15 | Pass | Document Verification |
| D07 | 2026-12-15 | Pass | Document Verification |
| D08 | 2026-12-15 | Pass | Credit Check |
| D09 | 2026-12-15 | Pass | Document Verification |
| D10 | 2026-12-15 | Pass | The PAN check must be valid before the credit check. Verify the PAN on the applicant first. |
| D11 | 2026-12-15 | Pass | Credit Check |
| D12 | 2026-12-15 | Pass | Document Verification |
| D13 | 2026-12-15 | Pass | Credit Check |
| D14 | 2026-12-15 | Pass | 7 days = true, 6 days = false |
| V13 | 2026-12-15 | Pass | days = 3 |
| W01 (flow script) | 2026-12-15 | Pass | none |
| S01 | 2026-12-15 | Pass | 20 allowed, 112 blocked, wrong: none |
| W02 | 2026-12-15 | Pass | none (emails over the daily limit: 154) |

### Role and report tests

`QA/role-tests/`, run on 2026-12-15 as the demo users: 12 passed, 0 failed.

| Test | What it proves |
|---|---|
| officerCannotApproveByHand | A Loan Officer cannot set the status to Approved |
| officerSubmitsAndBranchManagerGetsTheRequest | Requests go to the officer's Branch Manager; 12 lakh is flagged for the Credit Head and 8 lakh is not |
| creditHeadQueueHasTheCreditHead | The Credit Head receives requests sent to the Credit Head queue |
| recordIsLockedAndRecallGoesBackToCreditCheck | The record is locked while approval is pending, and a recall returns it to Credit Check |
| supportCannotSeeRestrictedFields | Support cannot see PAN, income, date of birth, score or FOIR; the other roles still see PAN and income |
| supportSeesOpenCaseLoansAndOperationsRecordsPayments | Support sees only loans with an open case; Operations sees all of them and can record a payment |
| onlyTheRightPeopleEditRatesAndCases | Only the Credit Head edits rates; the North manager edits complaints and the Credit Head does not |
| totalsMatchAQuery | Pipeline, Overdue EMIs, Integration Failures and Applicants reports match a direct query |
| approvalAndDisbursementReportsMatchAQuery | Approval Rate, Approval Turnaround and both disbursement reports match a direct query |
| southManagerDoesNotSeeNorthPipeline | The South manager's pipeline report does not include North |
| eachManagerOpensOnlyTheirOwnWeeklyDashboard | Each Branch Manager opens only their own weekly dashboard, and all three managers can subscribe |
| approvalCreatesOneOperationsTaskAndOneAuditRow | One approval creates one Operations task and one audit row |

Officer Performance and Applications by Risk open without errors, but their totals have not been compared with a query.

### Checks to do by hand

| Check | How |
|---|---|
| Approve and reject | As Priya, submit LA-2144 (8 lakh) and LA-2145 (12 lakh). As Arjun, reject the first and approve the second. As Meera, approve the second. Rejecting must ask for the real reason before the email goes out |
| A real email | Submit an application for an applicant whose email address is yours |
| Pages | Open an application, an applicant, a loan account and the home page as Priya, Arjun, Kiran and Sana |
| Dashboard | Open it as Arjun and check that all 6 parts show |
| Timed runs | On 2026-12-16, check that Missing Documents Hold (2 AM) and EMI Due Reminder (8 AM) ran without a fault row in Integration Log |
| Complaint escalation | Leave a test complaint open for 24 hours and check that it moves to Complaint Escalations |

## Defects found

All seven are fixed, and each fix is covered by a test above.

1. **Fixed in T01. EMI was blank for every loan with a rate above 0.** Salesforce works out `a * b ^ n` as `(a * b) ^ n`, so the formula overflowed. The power now has brackets.
2. **Fixed in T02. An application could be rejected without a reason (BR-21).** The approver is the exception: a rejection there records a holding text, and the email waits until the officer saves the real reason.
3. **Fixed in T02. The status could be set to Approved by hand.** Only the approval process can do it now, or someone with the `Manage_Loan_Status` permission.
4. **Fixed in T02. An application with no credit score could move to Pending Approval.**
5. **Fixed in T02. A low score saved together with the move to Credit Check gave an error.** It is now rejected with a reason.
6. **Fixed in T01. An applicant was refused on their 21st birthday.**
7. **Fixed in T03. Support Agents could see PAN, income and date of birth (BR-42).** The fields are no longer required on the field itself; `VR_Required_Details` requires them.

Found and fixed while testing:

8. Making a field not required gave every profile access to it. The access was removed from all profiles except System Administrator.
9. Nobody could create a complaint, because no permission gave access to the Loan Complaint record type.
10. An application created without a status was refused. New applications now start in Draft.
11. Managers and Operations could not open any report. They now have Run Reports.
