# LoanEase: documentation

What has been built and why, for the admins and developers who maintain it.

## Overview

The admin (no-code) foundation is in `force-app/main/default/`. There is no Apex or LWC yet. The details are in:

- `LoanEase-Admin-Setup.pdf`: what was set up, the security model, hand-off notes and manual steps.
- `LoanEase-BRD-Completion.pdf`: the status of each BRD requirement.

## Components

| Area | Where | What is there |
|---|---|---|
| Data model | `objects/` | 10 custom objects, Case fields, the `Loan_Approved__e` event and 3 custom metadata types |
| Settings | `customMetadata/`, `labels/` | 11 setting records and 15 labels |
| Low score rejection | `flows/Auto_Reject_Low_Score` | Rejects an application in Credit Check when the score is below 600 (BR-10) |
| Approval level | `flows/Set_Approval_Level` | Flags loans above 10 lakh for Credit Head approval |
| Approval | `approvalProcesses/` | Step 1 is the submitter's manager, step 2 is the Credit Head queue for flagged loans |
| Security | `roles/`, `groups/`, `queues/`, `sharingRules/`, `permissionsets/` | Access for officers, approvers, operations, support, portal and integration users |
| App | `applications/`, `pathAssistants/`, `tabs/`, `layouts/` | The LoanEase app and a Path for each loan type |

## Maintenance notes

From the Admin Setup PDF:

- **Read-only system fields:** rate, credit score, documents verified, approved and submitted dates, assigned officer and the Credit Head flag are read-only for users. Apex that writes them must run in system mode.
- **D-01:** `Applicant__c` on the application is a required lookup, not the master-detail the BRD asks for, so that the application has its own owner, approval process and Apex sharing.
- **D-02:** there is one Loan Account per application. Set `Application_Unique_Key__c` to the application Id, because a lookup cannot be unique.

## Known limits

- The approval process is inactive. Activate it after users have managers.
- `Integration_Setting__mdt` refers to the Named Credentials `Credit_Bureau_NC`, `KYC_NC` and `Rates_NC`, which are not in this project yet.
- `manifest/package.xml` lists only code types, so deploying with it skips objects, flows and permission sets. Use `--source-dir force-app`.
- Pending admin and developer work is listed in `LoanEase-BRD-Completion.pdf`.
