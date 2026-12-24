# LoanEase

A Salesforce loan origination and servicing application for personal, home and car loans, built declaratively and designed for an Apex and integration layer to follow.

![Salesforce API](https://img.shields.io/badge/Salesforce_API-v68.0-00A1E0?logo=salesforce&logoColor=white)
![Flow](https://img.shields.io/badge/Automation-16_Flows-5A4FCF)
![Platform Events](https://img.shields.io/badge/Events-Platform_Events-1798C1)
![Status](https://img.shields.io/badge/Status-Declarative_layer_complete-2E844A)

## Contents

- [Overview](#overview)
- [Project status](#project-status)
- [Key features](#key-features)
- [Architecture](#architecture)
- [Data model](#data-model)
- [Implementation details](#implementation-details)
- [Security model](#security-model)
- [Project structure](#project-structure)
- [Installation and setup](#installation-and-setup)
- [Testing](#testing)
- [Known limitations](#known-limitations)
- [Planned work](#planned-work)
- [Author](#author)

## Overview

A loan passes through many hands: the officer checks documents, managers approve, operations disburse and support answers complaints. LoanEase tracks that work in one application, with eligibility rules, approvals and customer emails built in.

It serves Loan Officers, Branch Managers, the Credit Head, Operations and Support Agents.

## Project status

| Area | Status |
|---|---|
| Data model, validation, approvals, flows and emails | Implemented |
| Role-based security, record pages, reports and dashboards | Implemented |
| Complaint queue and 24-hour escalation | Implemented |
| Apex, LWC and external integrations | Planned |
| Applicant portal, partner API and AI features | Planned |

Task-level progress is in [`Requirements/build-tasks.md`](Requirements/build-tasks.md).

## Key features

- **Eligibility checks.** Rules cover age, income, PAN format, credit consent and home loan value.
- **One applicant per PAN.** Matching and duplicate rules block a second registration, even if the user cannot see the first.
- **Document tracking.** Flows compare uploaded and verified documents with the list for each product, then hold or advance the application.
- **Credit decisions.** Scores below 600 are rejected automatically. The EMI, risk category and FOIR (the share of income that goes to the loan payment) are calculated.
- **Two-level approval.** The Branch Manager approves first, and loans above INR 10 lakh also go to the Credit Head.
- **Event-driven handover.** Approval publishes a platform event, which creates an Operations task and an audit record.
- **Customer emails.** Eleven templates cover receipt, documents, decisions, reminders and complaints.
- **Error logging.** Flow failures are written to `Integration_Log__c`.

## Architecture

```mermaid
flowchart TD
    Staff([Officers, Managers, Operations]) --> App[LoanEase Lightning app]
    Support([Support Agents]) --> Console[LoanEase Support console]
    App --> LA[(Loan_Application__c)]
    Console --> Case[(Case)]
    LA --> VR[Validation rules]
    LA --> RF[Record-triggered flows]
    Docs[(Loan_Document__c)] --> RF
    Sched[Scheduled flows] --> LA
    CMDT[[Loan_Product_Setting__mdt]] --> RF
    LA --> AP[Approval process]
    AP -->|Approved| Pub[Publish_Loan_Approved]
    Pub --> Evt{{Loan_Approved__e}}
    Evt --> Sub[Loan_Approved_Subscriber]
    Sub --> Task[Operations task]
    Sub --> Log[(Integration_Log__c)]
    RF --> Mail[Send_Status_Email]
    RF -->|on failure| Log
```

### Application lifecycle

```mermaid
stateDiagram-v2
    [*] --> Draft
    Draft --> Submitted
    Submitted --> DocVerification
    DocVerification --> OnHold: Documents missing after 7 days
    OnHold --> DocVerification: All documents uploaded
    DocVerification --> CreditCheck: Documents and KYC valid
    CreditCheck --> Rejected: Score below 600
    CreditCheck --> PendingApproval: FOIR 50% or less
    PendingApproval --> Approved
    PendingApproval --> Rejected
    Approved --> Disbursed
    Disbursed --> Active
    Active --> Closed
    DocVerification: Document Verification
    OnHold: On Hold
    CreditCheck: Credit Check
    PendingApproval: Pending Approval
```

The diagram shows the main path. An application can also be withdrawn at any time before approval, and `VR_Status_Transition` blocks every change that is not allowed.

## Data model

```mermaid
erDiagram
    Applicant__c ||--o{ Loan_Application__c : "lookup"
    Loan_Product__c ||--o{ Loan_Application__c : "lookup"
    Loan_Application__c ||--o{ Loan_Document__c : "master-detail"
    Loan_Application__c ||--o{ Credit_Check__c : "lookup"
    Loan_Application__c ||--o{ Application_Guarantor__c : "master-detail"
    Applicant__c ||--o{ Application_Guarantor__c : "master-detail"
    Applicant__c ||--o{ Loan_Account__c : "master-detail"
    Loan_Application__c ||--o| Loan_Account__c : "lookup"
    Loan_Account__c ||--o{ EMI_Schedule__c : "master-detail"
    Loan_Account__c ||--o{ Payment__c : "lookup"
    EMI_Schedule__c ||--o{ Payment__c : "lookup"
```

There are ten custom objects. `Integration_Log__c`, not shown, stores audit and error records. The project also has one platform event and three custom metadata types for product, integration and trigger settings.

## Implementation details

### Automation

| Flow | Runs | Purpose |
|---|---|---|
| `Set_Approval_Level`, `Stamp_Status_Dates` | Before save | Flag large loans and record key dates |
| `Document_Verification_Complete` | After save | Advances an application when its documents are ready |
| `PAN_Valid_Advance_Applications` | After save | Advances applications that were waiting for KYC |
| `Auto_Reject_Low_Score` | After save | Rejects scores below 600 |
| `Missing_Documents_Hold` | Daily | Holds applications with documents missing after 7 days |
| `EMI_Due_Reminder` | Daily | Emails applicants 3 days before an EMI is due |
| `Publish_Loan_Approved`, `Loan_Approved_Subscriber` | On approval | Hand the loan to Operations through an event |
| `Withdraw_Application` | Screen flow | Withdraws an application before approval |

Shared subflows send the emails and log the faults. The full list is in [`flows/`](force-app/main/default/flows).

### Design decisions

- **One owner for each status change.** Exactly one flow, user or process performs each transition, so automations do not compete.
- **Approval cannot be bypassed.** A validation rule allows `Approved` only through the approval process, except for administrators with `Manage_Loan_Status`.
- **Product limits in custom metadata.** Rates, limits and required documents are stored as settings.
- **Dashboard follows the viewer.** Branch Managers see only their own team's data.

## Security model

| Control | Configuration |
|---|---|
| Record access | Applicants and applications are Private, opened through roles, public groups and sharing rules |
| Permission sets | Nine sets by job function, plus a Branch Manager permission set group with a muting set |
| Sensitive fields | Support Agents cannot see PAN, income, date of birth, credit score or FOIR |
| Restriction rule | Support Agents see only loan accounts with an open case |

## Project structure

```text
LoanEase/
├── force-app/main/default/
│   ├── objects/              Objects, events, metadata types and validation rules
│   ├── flows/                16 flows
│   ├── approvalProcesses/    Loan application approval
│   ├── customMetadata/       Product, integration and trigger settings
│   ├── permissionsets/       Role-based access
│   ├── flexipages/           Record and home pages
│   ├── email/                11 email templates
│   └── reports/, dashboards/ Operational reporting
├── QA/                       Test scenarios, results and role tests
├── scripts/apex/             Rollback tests and demo setup
├── data/                     Sample products and applicants
├── Requirements/             Business requirements, tasks and build prompts
└── docs/                     Solution documentation
```

Read next: [solution documentation](docs/LoanEase-documentation.md) · [business requirements (PDF)](docs/LoanEase-BRD.pdf) · [test scenarios](QA/test-scenarios.md)

## Installation and setup

**Prerequisites:** [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli), Git, and a Developer Edition or sandbox org.

> Installation in a new org has not been tested yet. Run the validation in step 3 first and resolve anything it reports.

1. Clone the repository and authorize an org.

   ```bash
   git clone https://github.com/Yugendrarepo/LoanEase.git
   cd LoanEase
   sf org login web --alias LoanEase
   ```

2. Exclude the three weekly dashboards, which name users from the original org. Add this line to `.forceignore`:

   ```text
   **/dashboards/LoanEase_Weekly_*/**
   ```

3. Validate, then deploy. Use `--source-dir`, because `manifest/package.xml` lists code types only.

   ```bash
   sf project deploy start --dry-run --source-dir force-app --target-org LoanEase
   sf project deploy start --source-dir force-app --target-org LoanEase
   ```

4. Give yourself access, then load the sample data.

   ```bash
   sf org assign permset --name LoanEase_Admin --target-org LoanEase
   sf data import tree --files data/products.json,data/applicants.json --target-org LoanEase
   ```

5. Optional: create six demo users, one for each role. The org needs enough free licences.

   ```bash
   sf apex run --file scripts/apex/create-demo-users.apex --target-org LoanEase
   ```

To use the weekly dashboards, set their `runningUser` values to your own users, remove the `.forceignore` line and deploy them.

## Testing

Recorded results from 15 December 2026:

| Suite | Passed | Failed |
|---|---:|---:|
| Scenario checks for rules, flows and status changes | 77 | 5 |
| Role, approval and report tests | 12 | 0 |

All five failures are requirements that need the planned Apex layer. The status test covers all 132 possible status changes in one bulk save.

```bash
# Scenario checks: all data is rolled back
sf apex run --file scripts/apex/admin-rollback-tests.apex --target-org LoanEase
sf apex run --file scripts/apex/flow-rollback-tests.apex --target-org LoanEase
sf apex run --file scripts/apex/status-rollback-tests.apex --target-org LoanEase

# Role and report tests: keep --dry-run so that nothing is saved
sf project deploy start --dry-run --metadata-dir QA/role-tests \
  --test-level RunSpecifiedTests --tests LoanEaseRoleTest --tests LoanEaseReportTest \
  --target-org LoanEase --wait 20
```

The role tests need the demo users. See [`QA/role-tests/README.md`](QA/role-tests/README.md). The project has no production Apex, so there is no coverage figure.

## Known limitations

- **KYC and credit scores are entered by hand,** because the external checks are not built. The Named Credentials in the integration settings are not in the repository.
- **Some rules are not enforced yet.** These include product amount and tenure limits, one open application per product, and automatic officer assignment.
- **Loan accounts and EMI schedules** are not created automatically, and payments do not update EMIs.
- **`Payment__c` is Public Read/Write** and should be reviewed before real use.
- **Email volume** is limited to 15 a day in a Developer Edition org.

## Planned work

These items are **not implemented**:

- Apex services for the EMI schedule, disbursement, payments and overdue processing.
- KYC, credit bureau and rate feed integrations.
- Lightning web components for document upload, credit score and live approval alerts.
- An applicant portal and a partner REST API.
- AI-assisted application summaries.

## Author

**Yugendra** · [GitHub](https://github.com/Yugendrarepo)
