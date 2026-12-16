# LoanEase: documentation

What has been built and why, for the admins and developers who maintain it.

## Overview

The no-code part of LoanEase is built and deployed. There is no Apex or LWC yet, and the customer portal, the automatic PAN check and the AI features are not started. `Requirements/build-tasks.md` shows the status of each task, and `QA/test-scenarios.md` has the latest test results.

`LoanEase-Admin-Setup.pdf` and `LoanEase-BRD-Completion.pdf` describe the project as it was on 2026-12-10. Where they differ from this page, this page is right.

## How an application moves

| Step | What happens | Done by |
|---|---|---|
| Draft to Submitted | The applicant gets a "received" email | User, then `Application_Status_Emails` |
| Submitted to Document Verification | | Officer |
| On Hold | Required documents are still missing 7 days after submission. The applicant is told once | `Missing_Documents_Hold`, daily at 2 AM |
| On Hold to Document Verification | All required documents are uploaded | `Document_Verification_Complete` |
| Document Verification to Credit Check | All required documents are verified **and** KYC Status is Valid | `Document_Verification_Complete` or `PAN_Valid_Advance_Applications` |
| Credit Check to Rejected | The score is below 600 | `Auto_Reject_Low_Score` |
| Credit Check to Pending Approval | Needs a credit score, and FOIR of 50% or less | Officer |
| Pending Approval to Approved or Rejected | Branch Manager first, then the Credit Head above 10 lakh | Approval process only |
| After approval | The applicant gets an email, and Operations gets one task | `Publish_Loan_Approved`, `Loan_Approved_Subscriber` |
| Withdrawn | Any time before approval | `Withdraw_Application` |

Each status change has one owner, so a flow and later a trigger can both use the Status field safely.

When an approver rejects, the approval process fills in a holding text as the reason. The applicant's email waits until the officer replaces it with the real reason.

## Components

| Area | Where | What is there |
|---|---|---|
| Data model | `objects/` | 10 custom objects, Case fields, the `Loan_Approved__e` event and 3 custom metadata types |
| Rules | `objects/*/validationRules/` | Status steps, approval only through the process, score before approval, KYC before credit check, required applicant details |
| One applicant per PAN | `matchingRules/`, `duplicateRules/` | Blocks a second applicant with the same PAN, even one the user cannot see |
| Settings | `customMetadata/`, `labels/` | 11 setting records and the messages users see |
| Automation | `flows/` | 16 flows. Each has a description in Setup |
| Approval | `approvalProcesses/` | Active. Step 1 is the submitter's manager, step 2 is the Credit Head queue for loans above 10 lakh |
| Emails | `email/unfiled$public/` | 11 templates with the prefix `LoanEase_`. Change the wording here, not in a flow |
| Complaints | `assignmentRules/`, `escalationRules/`, `queues/` | Cases go to Loan Support, and to Complaint Escalations after 24 hours |
| Security | `roles/`, `groups/`, `sharingRules/`, `permissionsets/`, `restrictionRules/` | Access by role. Support sees only loans with an open case, and never PAN, income or date of birth |
| Pages | `flexipages/`, `quickActions/` | Application, Applicant, Loan Account and Home pages; Withdraw and Record Payment buttons |
| Apps | `applications/` | LoanEase, and the LoanEase Support console |
| Reports | `reports/`, `reportTypes/`, `dashboards/` | 7 reports, 4 small ones that only feed the dashboard, 2 report types, the Manager Dashboard and 3 copies for the Monday email |

## Reports and dashboard

The dashboard runs as the person looking at it, so each Branch Manager sees only their own team. Managers, the Credit Head and Operations can run reports.

Salesforce does not allow email subscriptions to a dashboard like that. For the Monday email there are three fixed copies, each in a private folder: `LoanEase Weekly: North`, `South` and `Credit Head`. Each one always shows what that manager can see, so do not share its folder with anyone else.

- To get the email, open the copy as that manager, click **Subscribe** and choose Weekly, Monday.
- When a manager changes, update the running user of their copy. The usernames in `dashboards/LoanEase_Weekly_*` belong to this org, so change them before deploying to another org.
- When the Manager Dashboard changes, change the three copies too.

- **Approval rate** is approved ÷ (approved + rejected), for applications **submitted this calendar year**. The BRD says "in the period" without defining it, and a rejected application has no decision date to use instead.
- **Officer Performance** uses the application owner as the officer.
- **Applications by Risk** counts every application that has a credit score.

## Demo users

The org had two free Salesforce licences. The other four users have Platform licences, which cannot open cases.

| User | Role | Licence |
|---|---|---|
| Meera Nair | Credit Head | Platform |
| Arjun Mehta | Branch Manager, North | Salesforce |
| Divya Menon | Branch Manager, South | Platform |
| Priya Sharma | Loan Officer, North | Platform |
| Kiran Das | Operations | Platform |
| Sana Khan | Support Agent | Salesforce |

No passwords are set. Use **Login** next to the user in Setup > Users.

## Approval test loans

`scripts/apex/create-approval-test-loans.apex` creates the applicant "Approval Test" and two loans owned by Priya that are ready to submit: 8 lakh and 12 lakh. They were created in the org on 2026-12-15 as LA-2144 and LA-2145.

## Maintenance notes

- **KYC Status is set by hand for now.** Until the PAN check is built (T11), an admin sets it to Valid on the applicant. Without it, the application stays in Document Verification.
- **Read-only system fields:** rate, credit score, documents verified, approved and submitted dates, assigned officer and the Credit Head flag are read-only for users. Apex that writes them must run in system mode.
- **`Manage_Loan_Status`** is a custom permission that lets an admin correct a status by hand. It is in LoanEase Admin only.
- **Flow faults** are saved in Integration Log with Integration Name "Flow", and appear in the Integration Failures report. A failed email does not stop the record from saving.
- **D-01:** `Applicant__c` on the application is a required lookup, not the master-detail the BRD asks for, so that the application has its own owner, approval process and Apex sharing.
- **D-02:** there is one Loan Account per application. Set `Application_Unique_Key__c` to the application Id, because a lookup cannot be unique.

## Differences from the BRD

- The complaint reply is sent by a flow, not an auto-response rule. The rule needs a fixed sender address stored in the files. The flow replies only when the case has an applicant.
- There is an extra template, Document Rejected, so the applicant is told which document to send again.
- `Auto_Reject_Low_Score` runs after the save, so that a score and status saved together work.
- Platform licence users, including the South manager, cannot see or take over complaints.

## Known limits

- **Emails:** a Developer Edition org sends 15 a day. Later ones fail and are logged.
- **Currency:** the org currency is US dollars, so amounts in emails, pages and reports show $ instead of ₹.
- **Withdrawing during approval:** the request must be recalled first, because a flow cannot recall it.
- **Deleting a case** does not update Has Open Case on the loan. Close the case instead.
- **Not enforced until the Apex is built:** copying the rate, product amount and tenure limits, one open application per product, officer assignment, marking EMIs Paid or Overdue, and creating the loan account and EMI schedule.
- **Placeholders for later components:** the application page has no score card, document upload or AI summary button, and the Loan Account page shows EMIs as a standard list.
- `Integration_Setting__mdt` refers to the Named Credentials `Credit_Bureau_NC`, `KYC_NC` and `Rates_NC`, which are not in this project yet.
- `Payment__c` is open to all internal users with object access (public read/write). Review this before real use.
- `manifest/package.xml` lists only code types, so deploying with it skips objects, flows and permission sets. Use `--source-dir force-app`.

## Undo

Backups of the org from before this work are outside the project, in `../backups/`. `2026-12-15-before-T02` also has the original Case rules, the Case page layout and the list of profile access that was removed.
