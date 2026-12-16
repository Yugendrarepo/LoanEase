// Status test for LoanEase: every possible status change, in one bulk save. Everything is rolled back at the end.
// Class T is a copy of the one in admin-rollback-tests.apex, because one anonymous script cannot call another.
// Run: sf apex run --file scripts/apex/status-rollback-tests.apex --target-org LoanEase --json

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
    Contact c = new Contact(LastName = ok.Name, Email = ok.Email__c); insert c; update new Applicant__c(Id = ok.Id, Contact__c = c.Id); // a real applicant has few applications

    // ---------- Every status change ----------
    List<String> st = new List<String>{ 'Draft', 'Submitted', 'Document Verification', 'On Hold', 'Credit Check', 'Pending Approval', 'Approved', 'Rejected', 'Withdrawn', 'Disbursed', 'Active', 'Closed' };
    Map<String, Set<String>> allowed = new Map<String, Set<String>>{
        'Draft' => new Set<String>{ 'Submitted', 'Withdrawn' },
        'Submitted' => new Set<String>{ 'Document Verification', 'On Hold', 'Withdrawn' },
        'Document Verification' => new Set<String>{ 'Credit Check', 'On Hold', 'Withdrawn' },
        'On Hold' => new Set<String>{ 'Document Verification', 'Withdrawn' },
        'Credit Check' => new Set<String>{ 'Pending Approval', 'Rejected', 'Withdrawn' },
        'Pending Approval' => new Set<String>{ 'Credit Check', 'Approved', 'Rejected', 'Withdrawn' },
        'Approved' => new Set<String>{ 'Disbursed' }, 'Disbursed' => new Set<String>{ 'Active' }, 'Active' => new Set<String>{ 'Closed' },
        'Rejected' => new Set<String>(), 'Withdrawn' => new Set<String>(), 'Closed' => new Set<String>() };
    List<Loan_Application__c> many = new List<Loan_Application__c>(); List<String> target = new List<String>(); List<String> src = new List<String>();
    for (String f : st) for (String to : st) if (f != to) {
        Loan_Application__c m = t.app(ok.Id, 'Personal', 300000, 36, 12.5);
        m.Documents_Verified__c = true; m.Credit_Score__c = 780; m.Rejection_Reason__c = 'test';
        many.add(m); target.add(to); src.add(f);
    }
    t.place(many, src);
    List<Loan_Application__c> ch = new List<Loan_Application__c>();
    for (Integer i = 0; i < many.size(); i++) ch.add(new Loan_Application__c(Id = many[i].Id, Status__c = target[i]));
    List<Database.SaveResult> rs = Database.update(ch, false);
    Integer okAllowed = 0, okBlocked = 0; String wrong = '';
    for (Integer i = 0; i < rs.size(); i++) {
        Boolean should = allowed.get(src[i]).contains(target[i]);
        if (rs[i].isSuccess() == should) { if (should) okAllowed++; else okBlocked++; } else wrong += src[i] + '>' + target[i] + ' ';
    }
    t.out('S01', wrong == '', 'All ' + rs.size() + ' possible status changes, in one bulk save', okAllowed + ' allowed, ' + okBlocked + ' blocked, wrong: ' + (wrong == '' ? 'none' : wrong));

    String flowErrors = '';
    // Developer Edition allows 15 emails a day and the bulk test needs more, so those rows are counted, not failed.
    Integer overLimit = 0;
    for (Integration_Log__c x : [SELECT Endpoint__c, Response_Body__c FROM Integration_Log__c WHERE Integration_Name__c = 'Flow' AND CreatedDate = TODAY AND CreatedById = :UserInfo.getUserId()]) {
        if (x.Response_Body__c.contains('daily limit')) overLimit++;
        else if (flowErrors.length() < 2000) flowErrors += x.Endpoint__c + ': ' + x.Response_Body__c.left(400).replace('\n', ' ') + ' ; ';
    }
    t.out('W02', flowErrors == '', 'No flow failed during these tests', (flowErrors == '' ? 'none' : flowErrors) + (overLimit > 0 ? ' (emails over the daily limit: ' + overLimit + ')' : ''));
} catch (Exception ex) {
    System.debug(LoggingLevel.ERROR, 'TEST|ERROR|-|Script stopped|' + ex.getMessage() + ' line ' + ex.getLineNumber());
} finally {
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'TEST|INFO|-|Rolled back|done');
}
