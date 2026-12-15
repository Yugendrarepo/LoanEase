# Requirements: LoanEase

Filled in from `docs/LoanEase-BRD-Completion.pdf` and `docs/LoanEase-Admin-Setup.pdf`. The full BRD v1.0 is `docs/LoanEase-BRD.pdf`. To look up one ID, search its text version, `brd.txt`.

The business need. Exact names and settings are in `specs.md`.

## 1. Business problem

_What is wrong or missing today, and who it affects._

## 2. What is needed

| BRD ref | Requirement |
|---|---|
| BR-01 | Applicant is 21 to 60 years old |
| BR-02 | Monthly income is at least 15,000 |
| BR-03 | PAN has the right format, is upper case and is unique |
| BR-04 | One open application per product |
| BR-05/06 | Limits and interest rate are copied from the product |
| BR-07 | A home loan is at most 80% of the property value |
| BR-08 | Each product has its own required documents |
| BR-09 | A new application goes to the least-loaded officer |
| BR-10 | A credit score under 600 is rejected automatically |
| BR-11 | Each application has a risk category |
| BR-12 | FOIR (share of income going to fixed payments) over 50% blocks Pending Approval |
| BR-13/14 | Credit bureau calls are retried, with one Credit Check record per pull |
| BR-20 | An application must meet entry criteria before approval |
| BR-21/22 | Rejection needs a reason, and an approved application is locked |
| BR-23 | Only the submitter can recall an approval request |
| BR-30 to 33 | EMI calculation, rounding and schedule |
| BR-34/35 | Overdue EMIs are marked and partial payments are handled |
| BR-36 | Reminder 3 days before an EMI is due |
| BR-37 to 39 | Rate sync, automatic loan closing and payment deletion handling |
| BR-40 | Cases go to the Loan Support queue |
| BR-41 | Cases escalate after 24 hours |
| BR-42 | Support Agents have restricted access |

## 3. Acceptance checks

- [ ] _A result that someone can check in the org._

## 4. Out of scope

_What this project will not do._
