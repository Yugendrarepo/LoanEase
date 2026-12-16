// Creates one test applicant and two loans ready for Priya to submit for approval: 8 lakh (Branch Manager only) and 12 lakh (Credit Head too).
// The applicant gets the email address of the person who runs the script, so the real applicant emails can be checked.
// It stops if the test applicant already exists. Only the first run creates anything.
// Run: sf apex run --file scripts/apex/create-approval-test-loans.apex --target-org LoanEase --json
Boolean REHEARSE = true; // true: undo everything at the end

Savepoint sp = Database.setSavepoint();
String pan = 'TESTP1234A';
if ([SELECT COUNT() FROM Applicant__c WHERE PAN_Number__c = :pan] > 0) {
    System.debug(LoggingLevel.ERROR, 'LOAN|The test applicant already exists. Nothing was created.');
} else {
    Id priya = [SELECT Id FROM User WHERE Username LIKE 'officer.north@%.loanease.demo' AND IsActive = true].Id;
    String mail = [SELECT Email FROM User WHERE Id = :UserInfo.getUserId()].Email;
    Applicant__c a = new Applicant__c(Name = 'Approval Test', Email__c = mail, Mobile__c = '9000000001', Date_of_Birth__c = Date.newInstance(1990, 1, 15),
        PAN_Number__c = pan, Monthly_Income__c = 150000, Credit_Consent__c = true, KYC_Status__c = 'Valid', OwnerId = priya);
    insert a;
    Map<String, Decimal> amounts = new Map<String, Decimal>{ 'Personal' => 800000, 'Car' => 1200000 };
    Map<String, List<String>> papers = new Map<String, List<String>>{
        'Personal' => new List<String>{ 'PAN', 'Aadhaar', 'Salary Slips' },
        'Car' => new List<String>{ 'PAN', 'Aadhaar', 'Salary Slips', 'Vehicle Quotation' } };
    List<Id> ids = new List<Id>();
    for (String t : amounts.keySet()) {
        Loan_Product__c p = [SELECT Id, Interest_Rate__c FROM Loan_Product__c WHERE Product_Type__c = :t AND Active__c = true LIMIT 1];
        Loan_Application__c l = new Loan_Application__c(Applicant__c = a.Id, Loan_Product__c = p.Id, Interest_Rate__c = p.Interest_Rate__c, Loan_Amount__c = amounts.get(t),
            Tenure_Months__c = 60, Employment_Type__c = 'Salaried', Employer_Name__c = 'Test Employer', Status__c = 'Submitted', OwnerId = priya,
            RecordTypeId = [SELECT Id FROM RecordType WHERE SobjectType = 'Loan_Application__c' AND DeveloperName = :t].Id);
        insert l;
        update new Loan_Application__c(Id = l.Id, Status__c = 'Document Verification');
        List<Loan_Document__c> docs = new List<Loan_Document__c>();
        for (String d : papers.get(t)) docs.add(new Loan_Document__c(Loan_Application__c = l.Id, Document_Type__c = d, Status__c = 'Verified'));
        insert docs; // the document flow moves the application to Credit Check
        update new Loan_Application__c(Id = l.Id, Credit_Score__c = 780);
        update new Loan_Application__c(Id = l.Id, Status__c = 'Pending Approval');
        ids.add(l.Id);
    }
    for (Loan_Application__c l : [SELECT Name, Status__c, Loan_Amount__c, EMI_Amount__c, FOIR__c, Requires_Credit_Head_Approval__c, Documents_Verified__c, Owner.Name FROM Loan_Application__c WHERE Id IN :ids ORDER BY Loan_Amount__c])
        System.debug(LoggingLevel.ERROR, 'LOAN|' + l.Name + '|' + l.Loan_Amount__c + '|' + l.Status__c + '|EMI ' + l.EMI_Amount__c + '|FOIR ' + l.FOIR__c + '|Credit Head ' + l.Requires_Credit_Head_Approval__c + '|documents verified ' + l.Documents_Verified__c + '|owner ' + l.Owner.Name);
    for (Integration_Log__c x : [SELECT Endpoint__c, Response_Body__c FROM Integration_Log__c WHERE Integration_Name__c = 'Flow' AND Success__c = false AND CreatedDate = TODAY]) System.debug(LoggingLevel.ERROR, 'LOAN|flow fault|' + x.Endpoint__c + '|' + x.Response_Body__c);
    if (REHEARSE) Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'LOAN|' + (REHEARSE ? 'Rehearsal: nothing was saved.' : 'Saved.'));
}
