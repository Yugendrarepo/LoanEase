# Test scenarios: LoanEase

Cover normal use, values at the limits, input that should be blocked, and a user with limited access.

## Scenarios

These scenarios run together from `scripts/apex/admin-rollback-tests.apex`, which uses made-up data and rolls everything back. Not covered: logging in as each role, sharing, approval routing, page layouts and the platform event.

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

## Results

Run in the LoanEase org on 2026-12-15: 42 passed, 20 failed.

| ID | Date | Pass or fail | Notes |
|---|---|---|---|
| A01 | 2026-12-15 | Pass | saved |
| A02 | 2026-12-15 | Pass | Applicant age must be between 21 and 60 years. |
| A03 | 2026-12-15 | Pass | Applicant age must be between 21 and 60 years. |
| A04 | 2026-12-15 | **Fail** | Defect 6: age formula. Applicant age must be between 21 and 60 years. |
| A05 | 2026-12-15 | Pass | saved |
| A06 | 2026-12-15 | Pass | Monthly income must be at least Rs 15,000. |
| A07 | 2026-12-15 | Pass | saved |
| A08 | 2026-12-15 | Pass | PAN must match the format AAAAA9999A. |
| A09 | 2026-12-15 | Pass | duplicate value found: PAN_Number__c duplicates value on record with id: a00gL00001nlMMvQAM |
| A10 | 2026-12-15 | Pass | duplicate value found: PAN_Number__c duplicates value on record with id: a00gL00001nlMMvQAM |
| A11 | 2026-12-15 | Pass | Consent for credit checks is required. |
| P01 | 2026-12-15 | Pass | Maximum amount must not be below the minimum amount. |
| P02 | 2026-12-15 | Pass | Maximum tenure must not be below the minimum tenure. |
| C01 | 2026-12-15 | Pass | saved |
| C02 | 2026-12-15 | **Fail** | Defect 1: EMI formula. org null, expected 16727 |
| C03 | 2026-12-15 | **Fail** | Defect 1: EMI formula. org null%, expected 27.88% |
| C04 | 2026-12-15 | Pass | Is_Open = true |
| C05 | 2026-12-15 | Pass | 750=Low 749=Medium 650=Medium 649=High |
| C06 | 2026-12-15 | Pass | TAT = 4.0 |
| C07 | 2026-12-15 | **Fail** | Not built yet (Apex). org 13889, expected 16727 |
| H01 | 2026-12-15 | Pass | Property value is required for Home loans. |
| H02 | 2026-12-15 | Pass | saved |
| H03 | 2026-12-15 | Pass | Home loan amount cannot exceed 80% of the property value. |
| F01 | 2026-12-15 | Pass | flag = false |
| F02 | 2026-12-15 | Pass | flag = true |
| L01 | 2026-12-15 | **Fail** | Defect 1: EMI formula. Draft > Submitted > Document Verification > Credit Check STOPPED at Pending Approval: Validation Formula "VR_FOIR_Limit" Invalid (Out of range argument to POWER() function) |
| L02 | 2026-12-15 | Pass | Draft > Submitted > Document Verification > Credit Check > Pending Approval > Approved > Disbursed > Active > Closed |
| G01 | 2026-12-15 | Pass | All required documents must be verified before the credit check. |
| G02 | 2026-12-15 | Pass | Rejected, reason: Credit score below minimum |
| G03 | 2026-12-15 | Pass | Credit Check |
| G04 | 2026-12-15 | **Fail** | Defect 5: score and status saved together. save: This status change is not allowed. Check the lifecycle transitions., status: Document Verification |
| G05 | 2026-12-15 | **Fail** | Defect 4: no score check. NOT BLOCKED, record saved |
| G06 | 2026-12-15 | **Fail** | Defect 1: EMI formula. Validation Formula "VR_FOIR_Limit" Invalid (Out of range argument to POWER() function) |
| G07 | 2026-12-15 | **Fail** | Defect 1: EMI formula. Validation Formula "VR_FOIR_Limit" Invalid (Out of range argument to POWER() function) |
| G07b | 2026-12-15 | Pass | FOIR is above 50%. This application cannot be submitted for approval. |
| G08 | 2026-12-15 | **Fail** | Defect 2: rejection rule. NOT BLOCKED, record saved |
| G09 | 2026-12-15 | Pass | saved |
| G10 | 2026-12-15 | Pass | Amount and tenure cannot change after approval. Create a new application. |
| G11 | 2026-12-15 | Pass | Amount and tenure cannot change after approval. Create a new application. |
| G12 | 2026-12-15 | **Fail** | Defect 3: status can be set by hand. NOT BLOCKED, record saved |
| S01 | 2026-12-15 | **Fail** | Defect 1: EMI formula. 19 allowed, 112 blocked, wrong: Credit Check>Pending Approval |
| D01 | 2026-12-15 | Pass | Add a comment explaining why the document was rejected. |
| D02 | 2026-12-15 | Pass | saved |
| D03 | 2026-12-15 | Pass | saved |
| D04 | 2026-12-15 | **Fail** | Not built yet (admin). Documents_Verified = false |
| V01 | 2026-12-15 | Pass | saved |
| V02 | 2026-12-15 | Pass | count = 1 |
| V03 | 2026-12-15 | Pass | duplicate value found: Application_Unique_Key__c duplicates value on record with id: a05gL00000SUIH7QAP |
| V04 | 2026-12-15 | Pass | badge shown |
| V05 | 2026-12-15 | Pass | saved |
| V06 | 2026-12-15 | Pass | Payment amount must be greater than zero. |
| V07 | 2026-12-15 | Pass | Payment date cannot be in the future. |
| V08 | 2026-12-15 | **Fail** | Not built yet (Apex). status = Overdue |
| V09 | 2026-12-15 | Pass | saved |
| V10 | 2026-12-15 | **Fail** | Not built yet (admin). owner is the user who created it |
| V11 | 2026-12-15 | **Fail** | Not built yet (admin). Has_Open_Case = false |
| X01 | 2026-12-15 | **Fail** | Not built yet (Apex). NOT BLOCKED, record saved |
| X02 | 2026-12-15 | **Fail** | Not built yet (Apex). NOT BLOCKED, record saved |
| X03 | 2026-12-15 | **Fail** | Not built yet (Apex). no officer assigned |
| Q01 | 2026-12-15 | **Fail** | Approval process is inactive. Process failed. First exception on row 0; first error: NO_APPLICABLE_PROCESS, No applicable approval process was found.: [] |
| M01 | 2026-12-15 | Pass | 3 product, 3 integration, 5 trigger |
| M02 | 2026-12-15 | Pass | all match |

## Defects found

1. **EMI is blank for every loan with a rate above 0.** Salesforce works out `a * b ^ n` as `(a * b) ^ n`, so the formula in `EMI_Amount__c` overflows. FOIR is then blank too, and `VR_FOIR_Limit` stops every move to Pending Approval. Putting brackets around each power gives the right EMI (16,727 for 5 lakh at 12.5% for 36 months), checked in memory only.
2. **An application can be rejected without a reason (BR-21).** `VR_Rejection_Reason` skips the save in which the status changes.
3. **The status can be set to Approved by hand.** New records skip `VR_Status_Transition`, and Loan Officer, Portal Applicant and Integration can all set the status when they create an application. Loan Officer and Portal Applicant can also change it later. Found by checking the permissions, not by logging in as each role.
4. **An application with no credit score can move to Pending Approval.**
5. **A low score saved together with the move to Credit Check gives an error instead of a rejection.** The flow changes the status to Rejected first, and that jump is not allowed. Saving the score afterwards works.
6. **An applicant is refused on their 21st birthday.** `Age__c` divides days by 365.2425, which gives 20.
7. **Support Agents can see PAN, income and date of birth (BR-42).** These fields are required, and Salesforce does not allow required fields to be hidden with field-level security. Found by checking the permissions, not by logging in as a Support Agent.
