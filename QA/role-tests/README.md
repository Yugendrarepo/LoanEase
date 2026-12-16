# Role and report tests

These tests check what each demo user can see and do, whether the report totals are right, and what happens after an approval. They run inside a check-only deployment, so neither the test classes nor the test data are saved in the org.

## Before you run them

The six demo users must exist. To create them, run `scripts/apex/create-demo-users.apex`.

## Run

From the project folder:

```
sf project deploy start --dry-run --metadata-dir QA/role-tests --test-level RunSpecifiedTests --tests LoanEaseRoleTest --tests LoanEaseReportTest --target-org LoanEase --wait 20 --json
```

Keep `--dry-run`. Without it, the test classes are saved in the org.

## What to know

- The tests never approve or reject a request. Do that by hand, logged in as the approver.
- Salesforce does not apply criteria-based sharing rules in tests, so the Support and Operations test shares the applicant itself. To check the real rules, query `UserRecordAccess` for the user.
- Do not run a report from an anonymous Apex script that relies on a rollback. Running a report ends the transaction, so the rollback fails.
