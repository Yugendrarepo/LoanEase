/**
 * Checks what each demo user can see and do. QA/role-tests/README.md says how to run it without saving it in the org.
 * Needs the users from scripts/apex/create-demo-users.apex. It never approves or rejects a request.
 */
@IsTest
private class LoanEaseRoleTest {
    static User person(String key) {
        String name = key + '@%.loanease.demo';
        return [SELECT Id, Name, ManagerId FROM User WHERE Username LIKE :name AND IsActive = true];
    }
    static Id recordType(String obj, String name) {
        return [SELECT Id FROM RecordType WHERE SobjectType = :obj AND DeveloperName = :name].Id;
    }
    static Loan_Product__c product() {
        Loan_Product__c p = new Loan_Product__c(Name = 'Car Loan', Product_Type__c = 'Car', Interest_Rate__c = 9.5, Min_Amount__c = 100000, Max_Amount__c = 2000000,
            Min_Tenure_Months__c = 12, Max_Tenure_Months__c = 84, Approval_Threshold__c = 1000000, Required_Document_Count__c = 4, Active__c = true);
        insert p;
        return p;
    }
    static Applicant__c applicant() {
        Applicant__c a = new Applicant__c(Name = 'Asha Verma', Email__c = 'asha@example.com', Mobile__c = '9000000000', Date_of_Birth__c = Date.today().addYears(-35),
            PAN_Number__c = 'QATES1234T', Monthly_Income__c = 300000, Credit_Consent__c = true, KYC_Status__c = 'Valid');
        insert a;
        return a;
    }
    /** An application owned by the officer, walked to the status by an admin. */
    static Loan_Application__c application(Id applicantId, Id productId, Decimal amount, List<String> path) {
        Loan_Application__c l = new Loan_Application__c(Applicant__c = applicantId, Loan_Product__c = productId, RecordTypeId = recordType('Loan_Application__c', 'Car'),
            Loan_Amount__c = amount, Tenure_Months__c = 60, Interest_Rate__c = 9.5, Documents_Verified__c = true, OwnerId = person('officer.north').Id);
        insert l;
        for (String s : path) {
            Loan_Application__c u = new Loan_Application__c(Id = l.Id, Status__c = s);
            if (s == 'Pending Approval') u.Credit_Score__c = 780;
            update u;
        }
        return l;
    }
    static final List<String> TO_PENDING = new List<String>{ 'Submitted', 'Document Verification', 'Credit Check', 'Pending Approval' };

    static Approval.ProcessResult submit(Id recordId) {
        Approval.ProcessSubmitRequest r = new Approval.ProcessSubmitRequest();
        r.setObjectId(recordId);
        return Approval.process(r);
    }

    @IsTest static void officerCannotApproveByHand() {
        Loan_Application__c l = application(applicant().Id, product().Id, 800000, TO_PENDING);
        System.runAs(person('officer.north')) {
            Database.SaveResult r = Database.update(new Loan_Application__c(Id = l.Id, Status__c = 'Approved'), false, AccessLevel.USER_MODE);
            Assert.isFalse(r.isSuccess(), 'The officer approved a loan by hand');
            Assert.isTrue(r.getErrors()[0].getMessage().contains('approval process'), r.getErrors()[0].getMessage());
        }
    }
    @IsTest static void officerSubmitsAndBranchManagerGetsTheRequest() {
        Id a = applicant().Id; Id p = product().Id;
        Loan_Application__c small = application(a, p, 800000, TO_PENDING);
        Loan_Application__c large = application(a, p, 1200000, TO_PENDING);
        User arjun = person('manager.north');
        System.runAs(person('officer.north')) {
            Assert.isTrue(submit(small.Id).isSuccess());
            Assert.isTrue(submit(large.Id).isSuccess());
        }
        List<ProcessInstanceWorkitem> w = [SELECT ActorId FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId IN :new List<Id>{ small.Id, large.Id }];
        Assert.areEqual(2, w.size());
        for (ProcessInstanceWorkitem i : w) Assert.areEqual(arjun.Id, i.ActorId, 'Step 1 must go to the Branch Manager of the officer');
        Map<Id, Loan_Application__c> m = new Map<Id, Loan_Application__c>([SELECT Requires_Credit_Head_Approval__c FROM Loan_Application__c WHERE Id IN :new List<Id>{ small.Id, large.Id }]);
        Assert.isFalse(m.get(small.Id).Requires_Credit_Head_Approval__c, '8 lakh must not need the Credit Head');
        Assert.isTrue(m.get(large.Id).Requires_Credit_Head_Approval__c, '12 lakh must need the Credit Head');
    }
    @IsTest static void creditHeadQueueHasTheCreditHead() {
        Id groupId = [SELECT Id FROM Group WHERE DeveloperName = 'Credit_Head_Group'].Id;
        Assert.areEqual(1, [SELECT COUNT() FROM GroupMember WHERE GroupId = :groupId AND UserOrGroupId = :person('credit.head').Id]);
        Assert.areEqual(1, [SELECT COUNT() FROM GroupMember WHERE Group.DeveloperName = 'Credit_Head_Approvals' AND UserOrGroupId = :groupId]);
    }
    @IsTest static void recordIsLockedAndRecallGoesBackToCreditCheck() {
        Loan_Application__c l = application(applicant().Id, product().Id, 800000, TO_PENDING);
        System.runAs(person('officer.north')) {
            Id instance = submit(l.Id).getInstanceId();
            Database.SaveResult r = Database.update(new Loan_Application__c(Id = l.Id, Employer_Name__c = 'Changed'), false, AccessLevel.USER_MODE);
            Assert.isFalse(r.isSuccess(), 'The record must be locked while approval is pending');
            Approval.ProcessWorkitemRequest recall = new Approval.ProcessWorkitemRequest();
            recall.setAction('Removed');
            recall.setWorkitemId([SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstanceId = :instance].Id);
            Assert.isTrue(Approval.process(recall).isSuccess());
        }
        Assert.areEqual('Credit Check', [SELECT Status__c FROM Loan_Application__c WHERE Id = :l.Id].Status__c);
    }
    @IsTest static void supportCannotSeeRestrictedFields() {
        System.runAs(person('support')) {
            Assert.isFalse(Schema.sObjectType.Applicant__c.fields.PAN_Number__c.isAccessible(), 'PAN');
            Assert.isFalse(Schema.sObjectType.Applicant__c.fields.Monthly_Income__c.isAccessible(), 'Income');
            Assert.isFalse(Schema.sObjectType.Applicant__c.fields.Date_of_Birth__c.isAccessible(), 'Date of birth');
            Assert.isFalse(Schema.sObjectType.Loan_Application__c.fields.Credit_Score__c.isAccessible(), 'Score');
            Assert.isFalse(Schema.sObjectType.Loan_Application__c.fields.FOIR__c.isAccessible(), 'FOIR');
        }
        for (String k : new List<String>{ 'officer.north', 'manager.north', 'credit.head', 'operations' }) {
            System.runAs(person(k)) {
                Assert.isTrue(Schema.sObjectType.Applicant__c.fields.PAN_Number__c.isAccessible(), k + ' must still see PAN');
                Assert.isTrue(Schema.sObjectType.Applicant__c.fields.Monthly_Income__c.isAccessible(), k + ' must still see income');
            }
        }
    }
    @IsTest static void supportSeesOpenCaseLoansAndOperationsRecordsPayments() {
        Id a = applicant().Id; Id p = product().Id;
        List<String> toActive = new List<String>(TO_PENDING);
        toActive.addAll(new List<String>{ 'Approved', 'Disbursed', 'Active' });
        Loan_Application__c l1 = application(a, p, 300000, toActive);
        Loan_Application__c l2 = application(a, p, 300000, toActive);
        Loan_Account__c open = new Loan_Account__c(Applicant__c = a, Loan_Application__c = l1.Id, Application_Unique_Key__c = l1.Id, Status__c = 'Active');
        Loan_Account__c quiet = new Loan_Account__c(Applicant__c = a, Loan_Application__c = l2.Id, Application_Unique_Key__c = l2.Id, Status__c = 'Active');
        insert new List<Loan_Account__c>{ open, quiet };
        insert new Case(RecordTypeId = recordType('Case', 'Loan_Complaint'), Subject = 'EMI looks wrong', Applicant__c = a, Loan_Account__c = open.Id, Complaint_Reason__c = 'Wrong EMI', Origin = 'Phone');
        Assert.isTrue([SELECT Has_Open_Case__c FROM Loan_Account__c WHERE Id = :open.Id].Has_Open_Case__c, 'The open case must set the flag on the loan');
        // Salesforce does not apply criteria-based sharing rules in tests, so the test shares the applicant the way Applicants_to_Support and Applicants_to_Operations do.
        insert new List<Applicant__Share>{ new Applicant__Share(ParentId = a, UserOrGroupId = person('support').Id, AccessLevel = 'Read'), new Applicant__Share(ParentId = a, UserOrGroupId = person('operations').Id, AccessLevel = 'Read') };
        EMI_Schedule__c emi = new EMI_Schedule__c(Loan_Account__c = open.Id, Installment_Number__c = 1, Due_Date__c = Date.today(), EMI_Amount__c = 5000, Status__c = 'Due');
        insert emi;
        System.runAs(person('support')) {
            Map<Id, Loan_Account__c> seen = new Map<Id, Loan_Account__c>([SELECT Id FROM Loan_Account__c WITH USER_MODE]);
            Assert.isTrue(seen.containsKey(open.Id), 'Support must see the loan with an open case');
            Assert.isFalse(seen.containsKey(quiet.Id), 'Support must not see the loan without a case');
        }
        System.runAs(person('operations')) {
            Assert.areEqual(2, [SELECT COUNT() FROM Loan_Account__c WITH USER_MODE], 'Operations must still see both loans');
            Database.SaveResult paid = Database.insert(new Payment__c(Loan_Account__c = open.Id, EMI_Schedule__c = emi.Id, Amount__c = 5000, Payment_Date__c = Date.today(), Payment_Mode__c = 'UPI'), false, AccessLevel.USER_MODE);
            Assert.isTrue(paid.isSuccess(), 'Operations must be able to record a payment: ' + paid.getErrors());
        }
    }
    @IsTest static void onlyTheRightPeopleEditRatesAndCases() {
        System.runAs(person('manager.north')) {
            Assert.isFalse(Schema.sObjectType.Loan_Product__c.isUpdateable(), 'Branch Managers must not edit rates');
            Assert.isTrue(Schema.sObjectType.Case.isUpdateable(), 'The North manager takes over complaints');
        }
        System.runAs(person('credit.head')) {
            Assert.isTrue(Schema.sObjectType.Loan_Product__c.isUpdateable(), 'The Credit Head owns rates');
            Assert.isFalse(Schema.sObjectType.Case.isUpdateable(), 'The Credit Head must not edit complaints');
        }
    }
}
