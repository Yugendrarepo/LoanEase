# LoanEase

LoanEase is a Salesforce app for personal, home and car loans. It covers the loan application, document and credit checks, approval, disbursement, EMI (monthly instalment) schedules, payments and complaints.

Read these before changing the related part:

- `Requirements/reqs.md`: the business need and acceptance checks.
- `Requirements/specs.md`: exact names, messages and settings. It wins over `Design/design.md`.
- `docs/LoanEase-documentation.md`: how each component works now, why, and the known limits.
- `QA/test-scenarios.md`: how the behaviour is tested.
- `Requirements/brd.txt`: the full BRD. Never read it whole. Search for the ID you need, such as BR-35, and read only those lines.

The metadata that gets deployed is in `force-app/main/default/`. Project skills are in `.claude/skills/`.

## Brief before every implementation

Before changing metadata, code or org configuration, read the current version and show the user this brief. It lets them catch a wrong assumption before anything changes, so write it in plain business language that a sales manager could follow.

- **Problem:** what is wrong or missing, and who it affects.
- **How it works today:** the current behaviour, taken from the files or the org, not from memory. For something new, how people manage without it.
- **What will change:** each component to be added, edited or removed, with its file.
- **How it will work after:** the same situation as "today", with the new behaviour and a real example.
- **Business impact:** what gets better, who has to work differently, and any risk or side effect on existing records.

Keep it in proportion: a changed error message needs a line for each heading. If something is unknown, say so. If a business decision is missing, ask and wait for the answer. Otherwise continue with the local files after showing the brief.

When the work is finished, report what actually changed, anything that differs from the brief, how it behaves now, and which checks ran with their results. Say clearly whether it is only in local files or also in the org.

## How to work

- Make the smallest change that solves the problem. If you notice something else worth fixing, mention it instead of changing it.
- Check names, picklist values and settings in the files or the org. Do not guess them.
- Check your work by reading the files, not from memory.
- When something fails, find the cause before trying a fix, and show the user the actual error.
- Explain things in plain English, and explain a Salesforce term the first time it comes up.

## Deployment

Deploy only to this project's own org, which `sf config get target-org` shows. Other orgs may be logged in on the same machine, so name it with `--target-org <alias>` on every command.

1. **Back up** the org's current version outside `force-app`, so the deployment can be undone:
   `sf project retrieve start --source-dir force-app --target-metadata-dir <backup folder> --unzip --target-org <alias> --json`
2. **Compare** the backup with the local files. If someone changed the org directly, show the user before overwriting it. This matters most for page layouts, because a deployment replaces the whole layout.
3. **Check only:**
   `sf project deploy start --dry-run --source-dir force-app --target-org <alias> --json`
   Fix the cause of any error. Do not get past one with `--ignore-errors` or `--ignore-conflicts`.
4. **Ask.** Show the check result, the components that will change, how to undo it, and whether the org is production. Deploy only after the user says yes. A yes covers that deployment only.
5. **Deploy** with the same command without `--dry-run`.
6. **Verify** in the org: run the test scenarios the change affects and report each result. A successful deployment does not prove the behaviour is right.

Also ask before deleting metadata or records, activating or deactivating automation, and changing existing data.

## Build standards

- Give every custom field a description, and grant access to it through a permission set, not a profile.
- Name components as words joined by underscores that say what they do, such as `Discount_Reason_Required`. Do not rename an API name that is already deployed, because other components refer to it.
- Fill in the description on flows and other automation, so an admin can understand them in Setup.
- Write error messages that tell the user what to do.
- Prefer configuration to code. Any new Apex class or LWC comes with tests.
- Do not hard-code record IDs, or put passwords or tokens in files.
- When behaviour changes, update the documentation and the affected test scenarios in the same piece of work. If the change departs from `specs.md`, point that out and update it once the user agrees.

## Things that break easily

When a problem comes up that the files do not make obvious, add it here with the reason.

- **Making a field not required gives every profile access to it.** Salesforce adds read and edit access. For PAN, income and date of birth, run `scripts/apex/remove-profile-access-to-restricted-fields.apex` afterwards, then the role tests.
- **Platform licences cannot have any Case access.** A permission set that includes Case cannot be assigned to those users. Keep Case access in `Complaint_Viewer` and `Complaint_Escalation`.
- **Lightning email templates have three limits.** They are sent only to a Contact, they do not accept fields from a related record (`Applicant__r.Name`), and the object they describe must have `enableActivities` on.
- **Lightning email template folders cannot be deployed with the CLI.** The templates are in `email/unfiled$public` with the prefix `LoanEase_`.
- **A new status needs changes in several places:** `VR_Status_Transition`, the three Path files, the status reports and the Loan Application page, which shows sections and buttons by status.
- **Dashboard tables name columns differently from reports.** A report uses `EMI_Schedule__c$Due_Date__c`; the dashboard uses `EMI_Schedule__c.Due_Date__c`, and a lookup ends in `.Name`.
- **Running a report in anonymous Apex breaks the rollback**, so test data can be saved. Test reports with `QA/role-tests/`.
- **"Cannot reach the target org" before a deployment** usually means the computer is short of memory and the check timed out. Run `sf org display --target-org LoanEase`, then try again.
