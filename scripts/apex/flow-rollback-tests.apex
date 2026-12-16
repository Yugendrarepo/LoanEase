// Flow tests for LoanEase: documents, PAN check, hold and reminders, using made-up data.
// Everything is rolled back at the end, so no records stay in the org and no emails are sent.
// Class T is a copy of the one in admin-rollback-tests.apex, because one anonymous script cannot call another.
// Run: sf apex run --file scripts/apex/flow-rollback-tests.apex --target-org LoanEase --json
// Output lines: TEST|<PASS or FAIL>|<id>|<what was tested>|<what happened>

public class T {
    public Map<String, Id> rt = new Map<String, Id>();
    public Map<String, Id> prod = new Map<String, Id>();
    public Integer panSeq = 1000;

    public void out(String id, Boolean ok, String what, String detail) {
        System.debug(LoggingLevel.ERROR, 'TEST|' + (ok ? 'PASS' : 'FAIL') + '|' + id + '|' + what + '|' + detail);
    }
    public String err(Database.SaveResult r) {
        return r.isSuccess() ? 'saved' : r.getErrors()[0].getMessage();
    }
    public String ins(SObject s) { return err(Database.insert(s, false)); }
    public String upd(SObject s) { return err(Database.update(s, false)); }
    public void saves(String id, String what, String res) { out(id, res == 'saved', what, res); }
    public void blocks(String id, String what, String res, String expected) {
        out(id, res.containsIgnoreCase(expected), what, res == 'saved' ? 'NOT BLOCKED, record saved' : res);
    }
    public Applicant__c person(String name, Decimal income) {
        panSeq++;
        return new Applicant__c(Name = name, Email__c = 'test.' + panSeq + '@example.com', Mobile__c = '9000000000',
            Date_of_Birth__c = Date.today().addYears(-35), PAN_Number__c = 'QATES' + panSeq + 'T',
            Monthly_Income__c = income, Credit_Consent__c = true, KYC_Status__c = 'Valid');
    }
    public Loan_Application__c app(Id applicant, String type, Decimal amount, Integer months, Decimal rate) {
        return new Loan_Application__c(Applicant__c = applicant, Loan_Product__c = prod.get(type), RecordTypeId = rt.get(type),
            Loan_Amount__c = amount, Tenure_Months__c = months, Interest_Rate__c = rate, Status__c = 'Draft');
    }
    public Loan_Application__c get(Id i) {
        return [SELECT Id, Name, Status__c, EMI_Amount__c, FOIR__c, Risk_Category__c, Is_Open__c, TAT_Days__c, Rejection_Reason__c,
            Requires_Credit_Head_Approval__c FROM Loan_Application__c WHERE Id = :i];
    }
    // An application must start as Draft or Submitted, so test records walk the real path to the status they need.
    public Map<String, List<String>> route = new Map<String, List<String>>{
        'Draft' => new List<String>(), 'Submitted' => new List<String>{ 'Submitted' }, 'Withdrawn' => new List<String>{ 'Withdrawn' },
        'Document Verification' => new List<String>{ 'Submitted', 'Document Verification' },
        'On Hold' => new List<String>{ 'Submitted', 'Document Verification', 'On Hold' },
        'Credit Check' => new List<String>{ 'Submitted', 'Document Verification', 'Credit Check' },
        'Rejected' => new List<String>{ 'Submitted', 'Document Verification', 'Credit Check', 'Rejected' },
        'Pending Approval' => new List<String>{ 'Submitted', 'Document Verification', 'Credit Check', 'Pending Approval' },
        'Approved' => new List<String>{ 'Submitted', 'Document Verification', 'Credit Check', 'Pending Approval', 'Approved' },
        'Disbursed' => new List<String>{ 'Submitted', 'Document Verification', 'Credit Check', 'Pending Approval', 'Approved', 'Disbursed' },
        'Active' => new List<String>{ 'Submitted', 'Document Verification', 'Credit Check', 'Pending Approval', 'Approved', 'Disbursed', 'Active' },
        'Closed' => new List<String>{ 'Submitted', 'Document Verification', 'Credit Check', 'Pending Approval', 'Approved', 'Disbursed', 'Active', 'Closed' } };
    public void place(List<Loan_Application__c> apps, List<String> statuses) {
        for (Loan_Application__c a : apps) a.Status__c = 'Draft';
        insert apps;
        for (Integer step = 0; step < 8; step++) {
            List<Loan_Application__c> u = new List<Loan_Application__c>();
            for (Integer i = 0; i < apps.size(); i++) {
                List<String> r = route.get(statuses[i]);
                if (step >= r.size()) continue;
                Loan_Application__c x = new Loan_Application__c(Id = apps[i].Id, Status__c = r[step]);
                if (r[step] == 'Pending Approval') x.Credit_Score__c = 780;
                if (r[step] == 'Rejected') x.Rejection_Reason__c = 'test';
                u.add(x);
            }
            if (!u.isEmpty()) update u;
        }
    }
    // Prepared in bulk, to stay inside the limit of 150 saves in one run.
    public Map<String, List<Loan_Application__c>> pool = new Map<String, List<Loan_Application__c>>();
    public void prepare(Id applicant, List<String> statuses) {
        List<Loan_Application__c> apps = new List<Loan_Application__c>();
        for (String s : statuses) {
            Loan_Application__c a = app(applicant, 'Personal', 300000, 36, 12.5);
            a.Documents_Verified__c = true;
            apps.add(a);
            if (!pool.containsKey(applicant + s)) pool.put(applicant + s, new List<Loan_Application__c>());
            pool.get(applicant + s).add(a);
        }
        place(apps, statuses);
    }
    public Loan_Application__c at(Id applicant, String status) {
        if (pool.containsKey(applicant + status) && !pool.get(applicant + status).isEmpty()) return pool.get(applicant + status).remove(0);
        Loan_Application__c a = app(applicant, 'Personal', 300000, 36, 12.5);
        a.Documents_Verified__c = true;
        place(new List<Loan_Application__c>{ a }, new List<String>{ status });
        return a;
    }
    public Decimal emi(Decimal p, Decimal annualRate, Integer n) {
        Double r = annualRate.doubleValue() / 1200;
        Double f = Math.pow(1 + r, n);
        return Decimal.valueOf(p.doubleValue() * r * f / (f - 1)).setScale(0, RoundingMode.HALF_UP);
    }
}

Savepoint sp = Database.setSavepoint();
try {
    T t = new T();
    for (RecordType r : [SELECT Id, DeveloperName FROM RecordType WHERE SobjectType = 'Loan_Application__c']) t.rt.put(r.DeveloperName, r.Id);
    for (Loan_Product__c p : [SELECT Id, Product_Type__c FROM Loan_Product__c WHERE Active__c = true]) t.prod.put(p.Product_Type__c, p.Id);

    Applicant__c ok = t.person('Asha Verma (test)', 60000); insert ok;

    // ---------- Documents ----------
    // One application per situation: PAN checked or not, employed or self-employed, on hold.
    Applicant__c noKyc = t.person('PAN Not Checked', 60000); noKyc.KYC_Status__c = 'Not Verified'; insert noKyc;
    Loan_Application__c w1 = t.app(ok.Id, 'Personal', 300000, 36, 12.5), w2 = t.app(noKyc.Id, 'Personal', 300000, 36, 12.5), w3 = t.app(ok.Id, 'Personal', 300000, 36, 12.5), w4 = t.app(ok.Id, 'Personal', 300000, 36, 12.5);
    w3.Employment_Type__c = 'Self-employed';
    t.place(new List<Loan_Application__c>{ w1, w2, w3, w4 }, new List<String>{ 'Document Verification', 'Document Verification', 'Document Verification', 'On Hold' });
    List<Loan_Document__c> docs = new List<Loan_Document__c>();
    for (Loan_Application__c x : new List<Loan_Application__c>{ w1, w2, w3 }) for (String dt1 : new List<String>{ 'PAN', 'Aadhaar', 'Salary Slips' })
        docs.add(new Loan_Document__c(Loan_Application__c = x.Id, Document_Type__c = dt1, Status__c = 'Uploaded'));
    for (String dt1 : new List<String>{ 'PAN', 'Aadhaar' }) docs.add(new Loan_Document__c(Loan_Application__c = w4.Id, Document_Type__c = dt1, Status__c = 'Uploaded'));
    insert docs;
    t.out('D05', t.get(w4.Id).Status__c == 'On Hold', 'On Hold stays while a document is missing', t.get(w4.Id).Status__c);
    insert new Loan_Document__c(Loan_Application__c = w4.Id, Document_Type__c = 'Salary Slips', Status__c = 'Uploaded');
    t.out('D06', t.get(w4.Id).Status__c == 'Document Verification', 'Uploading the last missing document ends the hold (UAT-06)', t.get(w4.Id).Status__c);
    update new List<Loan_Document__c>{ new Loan_Document__c(Id = docs[0].Id, Status__c = 'Verified'), new Loan_Document__c(Id = docs[1].Id, Status__c = 'Verified') };
    t.out('D07', t.get(w1.Id).Status__c == 'Document Verification', 'Two of three verified does not move the application', t.get(w1.Id).Status__c);
    update new Loan_Document__c(Id = docs[2].Id, Status__c = 'Verified');
    t.out('D08', t.get(w1.Id).Status__c == 'Credit Check', 'The last verified document moves the application to Credit Check (US-13)', t.get(w1.Id).Status__c);
    update new List<Loan_Document__c>{ new Loan_Document__c(Id = docs[3].Id, Status__c = 'Verified'), new Loan_Document__c(Id = docs[4].Id, Status__c = 'Verified'), new Loan_Document__c(Id = docs[5].Id, Status__c = 'Verified') };
    t.out('D09', t.get(w2.Id).Status__c == 'Document Verification', 'Verified documents without a valid PAN check do not move the application (Q5)', t.get(w2.Id).Status__c);
    t.blocks('D10', 'Moving to Credit Check by hand without a valid PAN check is blocked (Q5)', t.upd(new Loan_Application__c(Id = w2.Id, Status__c = 'Credit Check')), 'PAN check');
    update new Applicant__c(Id = noKyc.Id, KYC_Status__c = 'Valid');
    t.out('D11', t.get(w2.Id).Status__c == 'Credit Check', 'The application moves when the PAN check becomes valid (Q5)', t.get(w2.Id).Status__c);
    update new List<Loan_Document__c>{ new Loan_Document__c(Id = docs[6].Id, Status__c = 'Verified'), new Loan_Document__c(Id = docs[7].Id, Status__c = 'Verified'), new Loan_Document__c(Id = docs[8].Id, Status__c = 'Verified') };
    t.out('D12', t.get(w3.Id).Status__c == 'Document Verification', 'Self-employed: salary slips are not enough (Q3)', t.get(w3.Id).Status__c);
    insert new Loan_Document__c(Loan_Application__c = w3.Id, Document_Type__c = 'Tax Returns', Status__c = 'Verified');
    t.out('D13', t.get(w3.Id).Status__c == 'Credit Check', 'Self-employed: tax returns complete the list (Q3)', t.get(w3.Id).Status__c);
    Loan_Application__c old = t.app(ok.Id, 'Personal', 300000, 36, 12.5); old.Submitted_Date__c = System.now().addDays(-7);
    Loan_Application__c recent = t.app(ok.Id, 'Personal', 300000, 36, 12.5); recent.Submitted_Date__c = System.now().addDays(-6);
    t.place(new List<Loan_Application__c>{ old, recent }, new List<String>{ 'Submitted', 'Submitted' });
    Map<Id, Loan_Application__c> od = new Map<Id, Loan_Application__c>([SELECT Documents_Overdue__c FROM Loan_Application__c WHERE Id IN :new List<Id>{ old.Id, recent.Id }]);
    t.out('D14', od.get(old.Id).Documents_Overdue__c && !od.get(recent.Id).Documents_Overdue__c, 'Documents are overdue after 7 days, not after 6 (FR-15)', '7 days = ' + od.get(old.Id).Documents_Overdue__c + ', 6 days = ' + od.get(recent.Id).Documents_Overdue__c);

    // ---------- EMI reminder ----------
    Loan_Application__c la1 = t.at(ok.Id, 'Active');
    Loan_Account__c ac = new Loan_Account__c(Applicant__c = ok.Id, Loan_Application__c = la1.Id, Application_Unique_Key__c = la1.Id, Status__c = 'Active');
    insert ac;
    List<EMI_Schedule__c> due = new List<EMI_Schedule__c>();
    for (Integer i : new List<Integer>{ 2, 3, 4 }) due.add(new EMI_Schedule__c(Loan_Account__c = ac.Id, Installment_Number__c = i, Due_Date__c = Date.today().addDays(i), EMI_Amount__c = 10036, Status__c = 'Due'));
    insert due;
    String rem = '';
    for (EMI_Schedule__c x : [SELECT Installment_Number__c FROM EMI_Schedule__c WHERE Id IN :due AND Reminder_Due_Today__c = true]) rem += x.Installment_Number__c;
    t.out('V13', rem == '3', 'Only the EMI due in exactly 3 days gets a reminder (BR-36)', 'days = ' + rem);

    String flowErrors = '';
    // Developer Edition allows 15 emails a day and the bulk test needs more, so those rows are counted, not failed.
    Integer overLimit = 0;
    for (Integration_Log__c x : [SELECT Endpoint__c, Response_Body__c FROM Integration_Log__c WHERE Integration_Name__c = 'Flow' AND CreatedDate = TODAY AND CreatedById = :UserInfo.getUserId()]) {
        if (x.Response_Body__c.contains('daily limit')) overLimit++;
        else if (flowErrors.length() < 2000) flowErrors += x.Endpoint__c + ': ' + x.Response_Body__c.left(400).replace('\n', ' ') + ' ; ';
    }
    t.out('W01', flowErrors == '', 'No flow failed during these tests', (flowErrors == '' ? 'none' : flowErrors) + (overLimit > 0 ? ' (emails over the daily limit: ' + overLimit + ')' : ''));
} catch (Exception ex) {
    System.debug(LoggingLevel.ERROR, 'TEST|ERROR|-|Script stopped|' + ex.getMessage() + ' line ' + ex.getLineNumber());
} finally {
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'TEST|INFO|-|Rolled back|done');
}
