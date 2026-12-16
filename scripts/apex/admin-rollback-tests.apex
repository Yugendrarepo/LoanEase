// Admin-layer tests for LoanEase, using made-up data.
// Everything is rolled back at the end, so no records stay in the org.
// Run: sf apex run --file scripts/apex/admin-rollback-tests.apex --target-org LoanEase --json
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

    // ---------- Applicants ----------
    Applicant__c ok = t.person('Asha Verma (test)', 60000);
    t.saves('A01', 'Valid applicant, age 35, income 60,000', t.ins(ok));
    Applicant__c a = t.person('Too Young', 60000); a.Date_of_Birth__c = Date.today().addYears(-20);
    t.blocks('A02', 'Age 20 is blocked (BR-01)', t.ins(a), 'between 21 and 60');
    a = t.person('Too Old', 60000); a.Date_of_Birth__c = Date.today().addYears(-61);
    t.blocks('A03', 'Age 61 is blocked (BR-01)', t.ins(a), 'between 21 and 60');
    a = t.person('Turns 21 Today', 60000); a.Date_of_Birth__c = Date.today().addYears(-21);
    t.saves('A04', 'Applicant whose 21st birthday is today is accepted (BR-01)', t.ins(a));
    a = t.person('Sixty', 60000); a.Date_of_Birth__c = Date.today().addYears(-60);
    t.saves('A05', 'Age exactly 60 is accepted (BR-01)', t.ins(a));
    t.blocks('A06', 'Income 14,999 is blocked (BR-02)', t.ins(t.person('Low Income', 14999)), 'at least Rs 15,000');
    t.saves('A07', 'Income exactly 15,000 is accepted (BR-02)', t.ins(t.person('Min Income', 15000)));
    a = t.person('Bad PAN', 60000); a.PAN_Number__c = 'ABC123';
    t.blocks('A08', 'PAN ABC123 is blocked (BR-03)', t.ins(a), 'AAAAA9999A');
    a = t.person('Dup PAN', 60000); a.PAN_Number__c = ok.PAN_Number__c;
    t.blocks('A09', 'Duplicate PAN is blocked (BR-03)', t.ins(a), 'already registered');
    a = t.person('Dup PAN lower', 60000); a.PAN_Number__c = ok.PAN_Number__c.toLowerCase();
    t.blocks('A10', 'Same PAN in lower case is blocked as duplicate (BR-03)', t.ins(a), 'already registered');
    a = t.person('No Consent', 60000); a.Credit_Consent__c = false;
    t.blocks('A11', 'No credit consent is blocked', t.ins(a), 'Consent');

    a = t.person('No PAN', 60000); a.PAN_Number__c = null;
    t.blocks('A12', 'Applicant without a PAN is blocked', t.ins(a), 'Enter the PAN');
    a = t.person('No Income', null);
    t.blocks('A13', 'Applicant without an income is blocked', t.ins(a), 'Enter the PAN');
    a = t.person('No Birth Date', 60000); a.Date_of_Birth__c = null;
    t.blocks('A14', 'Applicant without a date of birth is blocked', t.ins(a), 'Enter the PAN');

    // ---------- Products ----------
    Loan_Product__c p = new Loan_Product__c(Name = 'Bad', Product_Type__c = 'Car', Interest_Rate__c = 9, Min_Amount__c = 500, Max_Amount__c = 100,
        Min_Tenure_Months__c = 12, Max_Tenure_Months__c = 24, Approval_Threshold__c = 1000000, Required_Document_Count__c = 3);
    t.blocks('P01', 'Product with maximum amount below minimum is blocked', t.ins(p), 'Maximum amount');
    p.Max_Amount__c = 1000; p.Max_Tenure_Months__c = 6;
    t.blocks('P02', 'Product with maximum tenure below minimum is blocked', t.ins(p), 'Maximum tenure');

    // ---------- Calculations ----------
    Loan_Application__c l = t.app(ok.Id, 'Personal', 500000, 36, 12.5);
    t.saves('C01', 'Personal loan of 5 lakh for 36 months is created', t.ins(l));
    Loan_Application__c g = t.get(l.Id);
    Decimal want = t.emi(500000, 12.5, 36);
    t.out('C02', g.EMI_Amount__c == want, 'EMI calculation (BR-30)', 'org ' + g.EMI_Amount__c + ', expected ' + want);
    Loan_Application__c twelve = t.app(ok.Id, 'Personal', 500000, 36, 12); insert twelve;
    t.out('C08', t.get(twelve.Id).EMI_Amount__c == 16607, 'BRD worked example: 5 lakh at 12% for 36 months (BR-30)', 'org ' + t.get(twelve.Id).EMI_Amount__c + ', expected 16607');
    Decimal wantFoir = (want / 60000 * 100).setScale(2);
    t.out('C03', g.FOIR__c != null && Math.abs(g.FOIR__c - wantFoir) < 0.02, 'FOIR calculation (BR-12)', 'org ' + g.FOIR__c + '%, expected ' + wantFoir + '%');
    t.out('C04', g.Is_Open__c, 'A new application counts as open', 'Is_Open = ' + g.Is_Open__c);
    Map<Integer, String> risk = new Map<Integer, String>{ 750 => 'Low', 749 => 'Medium', 650 => 'Medium', 649 => 'High' };
    String got = ''; Boolean good = true;
    for (Integer s : risk.keySet()) {
        t.upd(new Loan_Application__c(Id = l.Id, Credit_Score__c = s));
        String rc = t.get(l.Id).Risk_Category__c; got += s + '=' + rc + ' '; if (rc != risk.get(s)) good = false;
    }
    t.out('C05', good, 'Risk category at 750, 749, 650 and 649 (BR-11)', got);
    t.upd(new Loan_Application__c(Id = l.Id, Submitted_Date__c = System.now().addDays(-4), Approved_Date__c = System.now()));
    t.out('C06', t.get(l.Id).TAT_Days__c == 4, 'Turnaround time of 4 days', 'TAT = ' + t.get(l.Id).TAT_Days__c);
    Loan_Application__c nr = t.app(ok.Id, 'Personal', 500000, 36, null);
    insert nr;
    t.out('C07', t.get(nr.Id).EMI_Amount__c == want, 'EMI is right when nobody enters a rate (needs rate copy, BR-05/06)', 'org ' + t.get(nr.Id).EMI_Amount__c + ', expected ' + want);

    // ---------- Home loan ----------
    Applicant__c rich = t.person('Vikram Rao (test)', 300000); insert rich;
    l = t.app(rich.Id, 'Home', 4000000, 240, 8.75);
    t.blocks('H01', 'Home loan without property value is blocked', t.ins(l), 'Property value is required');
    l = t.app(rich.Id, 'Home', 4000000, 240, 8.75); l.Property_Value__c = 5000000;
    t.saves('H02', 'Home loan at exactly 80% of property value is accepted (BR-07)', t.ins(l));
    l = t.app(rich.Id, 'Home', 4000001, 240, 8.75); l.Property_Value__c = 5000000;
    t.blocks('H03', 'Home loan above 80% is blocked (BR-07)', t.ins(l), '80%');

    // ---------- Approval level flow ----------
    l = t.app(rich.Id, 'Personal', 1000000, 60, 12.5); insert l;
    t.out('F01', !t.get(l.Id).Requires_Credit_Head_Approval__c, 'Exactly 10 lakh does not need the Credit Head', 'flag = ' + t.get(l.Id).Requires_Credit_Head_Approval__c);
    t.upd(new Loan_Application__c(Id = l.Id, Loan_Amount__c = 1000001));
    t.out('F02', t.get(l.Id).Requires_Credit_Head_Approval__c, 'Above 10 lakh needs the Credit Head', 'flag = ' + t.get(l.Id).Requires_Credit_Head_Approval__c);

    // ---------- Full happy path: a normal 12.5% loan, then a 0% loan ----------
    for (Decimal rate : new List<Decimal>{ 12.5, 0 }) {
    l = t.app(ok.Id, 'Personal', 500000, 36, rate); insert l;
    String path = 'Draft'; String stop = '';
    for (String s : new List<String>{ 'Submitted', 'Document Verification', 'Credit Check', 'Pending Approval', 'Approved', 'Disbursed', 'Active', 'Closed' }) {
        Loan_Application__c u = new Loan_Application__c(Id = l.Id, Status__c = s);
        if (s == 'Credit Check') u.Documents_Verified__c = true;
        if (s == 'Pending Approval') u.Credit_Score__c = 780;
        String res = t.upd(u);
        if (res != 'saved') { stop = s + ': ' + res; break; }
        path += ' > ' + s;
    }
    t.out(rate == 0 ? 'L02' : 'L01', stop == '', 'Application at ' + rate + '% goes from Draft to Closed', path + (stop == '' ? '' : ' STOPPED at ' + stop));
    }

    // ---------- Gates ----------
    t.prepare(ok.Id, new List<String>{ 'Credit Check', 'Credit Check', 'Credit Check', 'Credit Check', 'Credit Check', 'Document Verification', 'Document Verification', 'Approved', 'Approved', 'Disbursed', 'Closed' });
    l = t.app(ok.Id, 'Personal', 300000, 36, 12.5); t.place(new List<Loan_Application__c>{ l }, new List<String>{ 'Document Verification' });
    t.blocks('G01', 'Credit Check without verified documents is blocked', t.upd(new Loan_Application__c(Id = l.Id, Status__c = 'Credit Check')), 'documents must be verified');
    l = t.at(ok.Id, 'Credit Check');
    t.upd(new Loan_Application__c(Id = l.Id, Credit_Score__c = 599));
    g = t.get(l.Id);
    t.out('G02', g.Status__c == 'Rejected' && g.Rejection_Reason__c == 'Credit score below minimum', 'Score 599 is rejected automatically with a reason (BR-10)', g.Status__c + ', reason: ' + g.Rejection_Reason__c);
    l = t.at(ok.Id, 'Credit Check');
    t.upd(new Loan_Application__c(Id = l.Id, Credit_Score__c = 600));
    t.out('G03', t.get(l.Id).Status__c == 'Credit Check', 'Score exactly 600 is not rejected (BR-10)', t.get(l.Id).Status__c);
    l = t.at(ok.Id, 'Document Verification');
    String r1 = t.upd(new Loan_Application__c(Id = l.Id, Status__c = 'Credit Check', Credit_Score__c = 550));
    t.out('G04', t.get(l.Id).Status__c == 'Rejected', 'Low score saved together with the move to Credit Check is rejected (BR-10)', 'save: ' + r1 + ', status: ' + t.get(l.Id).Status__c);
    l = t.app(ok.Id, 'Personal', 300000, 36, 0); l.Documents_Verified__c = true; t.place(new List<Loan_Application__c>{ l }, new List<String>{ 'Credit Check' });
    t.blocks('G05', 'Moving to Pending Approval with no credit score is blocked', t.upd(new Loan_Application__c(Id = l.Id, Status__c = 'Pending Approval')), 'score');
    Applicant__c half = t.person('Half Income', t.emi(300000, 12.5, 36) * 2); insert half;
    l = t.at(half.Id, 'Credit Check');
    t.saves('G06', 'FOIR of exactly 50% can go to Pending Approval (BR-12)', t.upd(new Loan_Application__c(Id = l.Id, Status__c = 'Pending Approval', Credit_Score__c = 700)));
    Applicant__c over = t.person('Over Income', t.emi(300000, 12.5, 36) * 2 - 100); insert over;
    l = t.at(over.Id, 'Credit Check');
    t.blocks('G07', 'FOIR above 50% is blocked with the right message (BR-12)', t.upd(new Loan_Application__c(Id = l.Id, Status__c = 'Pending Approval', Credit_Score__c = 700)), 'above 50%');
    Applicant__c low = t.person('Zero Rate', 30000); insert low;
    l = t.app(low.Id, 'Personal', 600000, 36, 0); l.Documents_Verified__c = true; t.place(new List<Loan_Application__c>{ l }, new List<String>{ 'Credit Check' });
    t.blocks('G07b', 'FOIR above 50% is blocked on a 0% loan, where the EMI formula works (BR-12)', t.upd(new Loan_Application__c(Id = l.Id, Status__c = 'Pending Approval', Credit_Score__c = 700)), 'above 50%');
    l = t.at(ok.Id, 'Credit Check');
    t.blocks('G08', 'Rejecting without a reason is blocked (BR-21)', t.upd(new Loan_Application__c(Id = l.Id, Status__c = 'Rejected')), 'rejection reason');
    l = t.at(ok.Id, 'Credit Check');
    t.saves('G09', 'Rejecting with a reason is accepted (BR-21)', t.upd(new Loan_Application__c(Id = l.Id, Status__c = 'Rejected', Rejection_Reason__c = 'Income not proven')));
    l = t.at(ok.Id, 'Approved');
    t.blocks('G10', 'Changing the amount after approval is blocked (BR-22)', t.upd(new Loan_Application__c(Id = l.Id, Loan_Amount__c = 350000)), 'cannot change after approval');
    t.blocks('G11', 'Changing the tenure after approval is blocked (BR-22)', t.upd(new Loan_Application__c(Id = l.Id, Tenure_Months__c = 48)), 'cannot change after approval');
    l = t.app(ok.Id, 'Personal', 300000, 36, 12.5); l.Status__c = 'Approved';
    t.blocks('G12', 'Creating an application that is already Approved is blocked', t.ins(l), 'status');

    l = t.at(ok.Id, 'Approved');
    Loan_Application__c dt = [SELECT Submitted_Date__c, Approved_Date__c FROM Loan_Application__c WHERE Id = :l.Id];
    t.out('G13', dt.Submitted_Date__c != null && dt.Approved_Date__c != null, 'Submitted and approved dates are filled in', 'submitted ' + dt.Submitted_Date__c + ', approved ' + dt.Approved_Date__c);

    // ---------- Documents and guarantor ----------
    Loan_Application__c d = t.at(ok.Id, 'Document Verification');
    t.blocks('D01', 'Rejecting a document without a comment is blocked', t.ins(new Loan_Document__c(Loan_Application__c = d.Id, Document_Type__c = 'PAN', Status__c = 'Rejected')), 'comment');
    t.saves('D02', 'Rejecting a document with a comment is accepted', t.ins(new Loan_Document__c(Loan_Application__c = d.Id, Document_Type__c = 'PAN', Status__c = 'Rejected', Reviewer_Comment__c = 'Blurred')));
    t.saves('D03', 'Guarantor can be linked to an application', t.ins(new Application_Guarantor__c(Loan_Application__c = d.Id, Guarantor__c = rich.Id, Relationship__c = 'Sibling')));
    l = t.app(ok.Id, 'Personal', 300000, 36, 12.5); t.place(new List<Loan_Application__c>{ l }, new List<String>{ 'Document Verification' });
    insert new List<Loan_Document__c>{
        new Loan_Document__c(Loan_Application__c = l.Id, Document_Type__c = 'PAN', Status__c = 'Verified'),
        new Loan_Document__c(Loan_Application__c = l.Id, Document_Type__c = 'Aadhaar', Status__c = 'Verified'),
        new Loan_Document__c(Loan_Application__c = l.Id, Document_Type__c = 'Salary Slips', Status__c = 'Verified') };
    Boolean dv = [SELECT Documents_Verified__c FROM Loan_Application__c WHERE Id = :l.Id].Documents_Verified__c;
    t.out('D04', dv, 'Documents Verified is ticked when all required documents are verified (BR-08)', 'Documents_Verified = ' + dv);

    // ---------- Loan account, EMI, payment, complaint ----------
    Loan_Application__c la1 = t.at(ok.Id, 'Disbursed'); Loan_Application__c la2 = t.at(ok.Id, 'Closed');
    Loan_Account__c ac = new Loan_Account__c(Applicant__c = ok.Id, Loan_Application__c = la1.Id, Application_Unique_Key__c = la1.Id, Status__c = 'Active', Disbursed_Amount__c = 300000, Outstanding_Principal__c = 300000, Interest_Rate__c = 12.5, Tenure_Months__c = 36);
    t.saves('V01', 'Loan account is created', t.ins(ac));
    t.ins(new Loan_Account__c(Applicant__c = ok.Id, Loan_Application__c = la2.Id, Application_Unique_Key__c = la2.Id, Status__c = 'Closed'));
    Decimal n = [SELECT Total_Active_Loans__c FROM Applicant__c WHERE Id = :ok.Id].Total_Active_Loans__c;
    t.out('V02', n == 1, 'Total Active Loans counts 1 active and ignores 1 closed', 'count = ' + n);
    t.blocks('V03', 'Second loan account for the same application is blocked (D-02)', t.ins(new Loan_Account__c(Applicant__c = ok.Id, Loan_Application__c = la1.Id, Application_Unique_Key__c = la1.Id, Status__c = 'Active')), 'duplicate');
    EMI_Schedule__c e = new EMI_Schedule__c(Loan_Account__c = ac.Id, Installment_Number__c = 1, Due_Date__c = Date.today().addDays(-5), EMI_Amount__c = 10036, Status__c = 'Overdue');
    insert e;
    t.out('V04', [SELECT Overdue_Badge__c FROM EMI_Schedule__c WHERE Id = :e.Id].Overdue_Badge__c == 'Overdue', 'Overdue badge appears on an overdue EMI', 'badge shown');
    t.saves('V05', 'Valid UPI payment is accepted', t.ins(new Payment__c(Loan_Account__c = ac.Id, EMI_Schedule__c = e.Id, Amount__c = 10036, Payment_Date__c = Date.today(), Payment_Mode__c = 'UPI')));
    t.blocks('V06', 'Payment of 0 is blocked', t.ins(new Payment__c(Loan_Account__c = ac.Id, EMI_Schedule__c = e.Id, Amount__c = 0, Payment_Date__c = Date.today(), Payment_Mode__c = 'UPI')), 'greater than zero');
    t.blocks('V07', 'Payment dated tomorrow is blocked', t.ins(new Payment__c(Loan_Account__c = ac.Id, EMI_Schedule__c = e.Id, Amount__c = 100, Payment_Date__c = Date.today().addDays(1), Payment_Mode__c = 'UPI')), 'future');
    String es = [SELECT Status__c FROM EMI_Schedule__c WHERE Id = :e.Id].Status__c;
    t.out('V08', es == 'Paid', 'EMI becomes Paid after full payment (BR-35)', 'status = ' + es);
    Id crt = [SELECT Id FROM RecordType WHERE SobjectType = 'Case' AND DeveloperName = 'Loan_Complaint'].Id;
    Case cs = new Case(RecordTypeId = crt, Subject = 'EMI looks wrong (test)', Applicant__c = ok.Id, Loan_Account__c = ac.Id, Complaint_Reason__c = 'Wrong EMI', Origin = 'Phone');
    Database.DMLOptions rules = new Database.DMLOptions(); rules.assignmentRuleHeader.useDefaultRule = true; cs.setOptions(rules); // as the Case screen does
    t.saves('V09', 'Loan complaint case is created', t.ins(cs));
    if (cs.Id != null) {
        String ow = [SELECT Owner.Name FROM Case WHERE Id = :cs.Id].Owner.Name;
        t.out('V10', ow == 'Loan Support', 'Complaint goes to the Loan Support queue (BR-40)', ow == 'Loan Support' ? 'owner = Loan Support' : 'owner is the user who created it');
        Boolean oc = [SELECT Has_Open_Case__c FROM Loan_Account__c WHERE Id = :ac.Id].Has_Open_Case__c;
        t.out('V11', oc, 'Loan account is flagged when a case is open', 'Has_Open_Case = ' + oc);
        t.upd(new Case(Id = cs.Id, Status = 'Closed'));
        oc = [SELECT Has_Open_Case__c FROM Loan_Account__c WHERE Id = :ac.Id].Has_Open_Case__c;
        t.out('V12', !oc, 'The flag turns off when the case is closed', 'Has_Open_Case = ' + oc);
    }

    // ---------- Rules that need Apex ----------
    l = t.app(rich.Id, 'Car', 300000, 36, 9.5); insert l;
    t.blocks('X01', 'Second open application for the same product is blocked (BR-04)', t.ins(t.app(rich.Id, 'Car', 300000, 36, 9.5)), 'open application');
    t.blocks('X02', 'Amount above the product maximum is blocked (BR-05)', t.ins(t.app(rich.Id, 'Personal', 9000000, 36, 12.5)), 'limits');
    t.out('X03', [SELECT Assigned_Officer__c FROM Loan_Application__c WHERE Id = :l.Id].Assigned_Officer__c != null, 'Officer is assigned automatically (BR-09)', 'no officer assigned');

    // ---------- Approval and settings ----------
    l = t.at(ok.Id, 'Credit Check'); t.upd(new Loan_Application__c(Id = l.Id, Status__c = 'Pending Approval', Credit_Score__c = 780));
    String ap;
    try { Approval.ProcessSubmitRequest q = new Approval.ProcessSubmitRequest(); q.setObjectId(l.Id); q.setSubmitterId([SELECT Id FROM User WHERE Username LIKE 'officer.north@%.loanease.demo' LIMIT 1].Id); /* the approver is the manager of the submitter */ ap = Approval.process(q).isSuccess() ? 'submitted' : 'failed'; }
    catch (Exception ex) { ap = ex.getMessage(); }
    t.out('Q01', ap == 'submitted', 'Application can be submitted for approval (BR-20)', ap);
    Integer m1 = Loan_Product_Setting__mdt.getAll().size(), m2 = Integration_Setting__mdt.getAll().size(), m3 = Trigger_Setting__mdt.getAll().size();
    t.out('M01', m1 == 3 && m2 == 3 && m3 == 5, 'All 11 setting records are in the org', m1 + ' product, ' + m2 + ' integration, ' + m3 + ' trigger');
    String diff = '';
    Map<String, Loan_Product_Setting__mdt> set1 = new Map<String, Loan_Product_Setting__mdt>();
    for (Loan_Product_Setting__mdt x : Loan_Product_Setting__mdt.getAll().values()) set1.put(x.Product_Type__c, x);
    for (Loan_Product__c x : [SELECT Product_Type__c, Interest_Rate__c, Min_Amount__c, Max_Amount__c, Min_Tenure_Months__c, Max_Tenure_Months__c, Approval_Threshold__c FROM Loan_Product__c WHERE Active__c = true]) {
        Loan_Product_Setting__mdt y = set1.get(x.Product_Type__c);
        if (y == null || y.Interest_Rate__c != x.Interest_Rate__c || y.Min_Amount__c != x.Min_Amount__c || y.Max_Amount__c != x.Max_Amount__c || y.Min_Tenure__c != x.Min_Tenure_Months__c || y.Max_Tenure__c != x.Max_Tenure_Months__c || y.Approval_Threshold__c != x.Approval_Threshold__c) diff += x.Product_Type__c + ' ';
    }
    t.out('M02', diff == '', 'Products match their settings', diff == '' ? 'all match' : 'different: ' + diff);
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
