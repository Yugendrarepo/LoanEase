/**
 * Checks report totals against a direct query, what each manager sees, and what happens after approval.
 * QA/role-tests/README.md says how to run it without saving it in the org.
 * SeeAllData is needed because a test can only open a saved report that way. The test data itself is never saved.
 */
@IsTest(SeeAllData=true)
private class LoanEaseReportTest {
    static User person(String key) {
        String name = key + '@%.loanease.demo';
        return [SELECT Id FROM User WHERE Username LIKE :name AND IsActive = true];
    }
    static Decimal total(String report, Integer column) {
        Id reportId = [SELECT Id FROM Report WHERE DeveloperName = :report AND FolderName = 'LoanEase Reports'].Id;
        Object v = Reports.ReportManager.runReport(reportId, false).getFactMap().get('T!T').getAggregates()[column].getValue();
        return v == null ? 0 : Decimal.valueOf(String.valueOf(v)).setScale(2);
    }
    static Decimal amount(Object v) { return (v == null ? 0 : (Decimal) v).setScale(2); }
    static Applicant__c applicant() {
        Contact c = new Contact(LastName = 'Report Test', Email = 'report.test@example.com');
        insert c;
        Applicant__c a = new Applicant__c(Name = 'Report Test', Contact__c = c.Id, Email__c = c.Email, Mobile__c = '9000000000', Date_of_Birth__c = Date.today().addYears(-35),
            PAN_Number__c = 'QREPT9999T', Monthly_Income__c = 300000, Credit_Consent__c = true, KYC_Status__c = 'Valid');
        insert a;
        return a;
    }
    static Loan_Application__c application(Id applicantId, Id ownerId, Decimal value, String status) {
        return new Loan_Application__c(Applicant__c = applicantId, OwnerId = ownerId, Loan_Amount__c = value, Status__c = status, Tenure_Months__c = 60, Interest_Rate__c = 12.5,
            Loan_Product__c = [SELECT Id FROM Loan_Product__c WHERE Product_Type__c = 'Personal' LIMIT 1].Id, Employment_Type__c = 'Salaried', Documents_Verified__c = true,
            RecordTypeId = [SELECT Id FROM RecordType WHERE SobjectType = 'Loan_Application__c' AND DeveloperName = 'Personal'].Id);
    }
    static void walk(Id id, List<String> path) {
        for (String s : path) {
            Loan_Application__c u = new Loan_Application__c(Id = id, Status__c = s);
            if (s == 'Pending Approval') u.Credit_Score__c = 780;
            update u;
        }
    }
    static final List<String> PIPELINE = new List<String>{ 'Submitted', 'Document Verification', 'On Hold', 'Credit Check', 'Pending Approval' };

    @IsTest static void totalsMatchAQuery() {
        Id a = applicant().Id;
        List<Loan_Application__c> apps = new List<Loan_Application__c>{ application(a, UserInfo.getUserId(), 100000, 'Submitted'), application(a, UserInfo.getUserId(), 200000, 'Submitted'), application(a, UserInfo.getUserId(), 400000, 'Draft') };
        insert apps;
        Loan_Account__c ac = new Loan_Account__c(Applicant__c = a, Loan_Application__c = apps[0].Id, Application_Unique_Key__c = apps[0].Id, Status__c = 'Active');
        insert ac;
        insert new List<EMI_Schedule__c>{
            new EMI_Schedule__c(Loan_Account__c = ac.Id, Installment_Number__c = 1, Due_Date__c = Date.today().addDays(-10), EMI_Amount__c = 5000, Status__c = 'Overdue'),
            new EMI_Schedule__c(Loan_Account__c = ac.Id, Installment_Number__c = 2, Due_Date__c = Date.today().addDays(20), EMI_Amount__c = 5000, Status__c = 'Due') };
        insert new List<Integration_Log__c>{ new Integration_Log__c(Integration_Name__c = 'Flow', Endpoint__c = 'Report test', Success__c = false), new Integration_Log__c(Integration_Name__c = 'Flow', Endpoint__c = 'Report test', Success__c = true) };
        Test.startTest();
        Assert.areEqual(amount([SELECT SUM(Loan_Amount__c) s FROM Loan_Application__c WHERE Status__c IN :PIPELINE][0].get('s')), total('Pipeline_by_Status', 0), 'Pipeline by Status');
        Assert.areEqual(amount([SELECT SUM(EMI_Amount__c) s FROM EMI_Schedule__c WHERE Status__c = 'Overdue'][0].get('s')), total('Overdue_EMIs', 0), 'Overdue EMIs');
        Assert.areEqual([SELECT COUNT() FROM Integration_Log__c WHERE Success__c = false AND CreatedDate = THIS_WEEK], total('Integration_Failures', 1).intValue(), 'Integration Failures');
        Integer rows = [SELECT COUNT() FROM Loan_Application__c] + [SELECT COUNT() FROM Applicant__c WHERE Id NOT IN (SELECT Applicant__c FROM Loan_Application__c)];
        Assert.areEqual(rows, total('Applicants_With_and_Without_Loans', 1).intValue(), 'Applicants with and without Loans');
        Test.stopTest();
    }
    @IsTest static void approvalAndDisbursementReportsMatchAQuery() {
        Id a = applicant().Id;
        List<Loan_Application__c> apps = new List<Loan_Application__c>{ application(a, UserInfo.getUserId(), 300000, 'Submitted'), application(a, UserInfo.getUserId(), 500000, 'Submitted') };
        insert apps;
        walk(apps[0].Id, new List<String>{ 'Document Verification', 'Credit Check', 'Pending Approval', 'Approved', 'Disbursed' });
        update new Loan_Application__c(Id = apps[0].Id, Disbursement_Date__c = Date.today());
        walk(apps[1].Id, new List<String>{ 'Document Verification', 'Credit Check' });
        update new Loan_Application__c(Id = apps[1].Id, Status__c = 'Rejected', Rejection_Reason__c = 'Credit score below minimum');
        List<String> paid = new List<String>{ 'Disbursed', 'Active', 'Closed' };
        List<String> approved = new List<String>{ 'Approved', 'Disbursed', 'Active', 'Closed' };
        Test.startTest();
        Decimal month = amount([SELECT SUM(Loan_Amount__c) s FROM Loan_Application__c WHERE Status__c IN :paid AND Disbursement_Date__c = THIS_MONTH][0].get('s'));
        Assert.areEqual(month, total('Disbursed_This_Month', 0), 'Disbursed This Month');
        Assert.areEqual(amount([SELECT SUM(Loan_Amount__c) s FROM Loan_Application__c WHERE Status__c IN :paid][0].get('s')), total('Disbursement_by_Product_and_Month', 0), 'Disbursement by Product and Month');
        Assert.areEqual([SELECT COUNT() FROM Loan_Application__c WHERE Approved_Date__c != null], total('Approval_Turnaround', 1).intValue(), 'Approval Turnaround');
        Decimal yes = [SELECT COUNT() FROM Loan_Application__c WHERE Status__c IN :approved AND Submitted_Date__c = THIS_YEAR];
        Decimal no = [SELECT COUNT() FROM Loan_Application__c WHERE Status__c = 'Rejected' AND Submitted_Date__c = THIS_YEAR];
        Decimal rate = total('Approval_Rate', 0);
        Assert.isTrue(rate == (yes / (yes + no)).setScale(2) || rate == (100 * yes / (yes + no)).setScale(2), 'Approval Rate: report ' + rate + ', query ' + yes + ' of ' + (yes + no));
        Test.stopTest();
    }
    @IsTest static void southManagerDoesNotSeeNorthPipeline() {
        // Loans already in the org are counted too.
        Decimal northBefore = amount([SELECT SUM(Loan_Amount__c) s FROM Loan_Application__c WHERE Status__c IN :PIPELINE AND Owner.UserRole.Name LIKE '%North%'][0].get('s'));
        Decimal southBefore = amount([SELECT SUM(Loan_Amount__c) s FROM Loan_Application__c WHERE Status__c IN :PIPELINE AND Owner.UserRole.Name LIKE '%South%'][0].get('s'));
        insert application(applicant().Id, person('officer.north').Id, 700000, 'Submitted');
        Decimal north, south;
        Test.startTest();
        System.runAs(person('manager.north')) { north = total('Pipeline_by_Status', 0); }
        System.runAs(person('manager.south')) { south = total('Pipeline_by_Status', 0); }
        Test.stopTest();
        Assert.areEqual(northBefore + 700000, north, 'The North manager must see the North application');
        Assert.areEqual(southBefore, south, 'The South manager must not see it');
    }
    @IsTest static void eachManagerOpensOnlyTheirOwnWeeklyDashboard() {
        Map<String, String> own = new Map<String, String>{ 'manager.north' => 'Weekly_North', 'manager.south' => 'Weekly_South' };
        for (String k : own.keySet()) {
            System.runAs(person(k)) {
                Set<String> seen = new Set<String>();
                for (Dashboard d : [SELECT DeveloperName FROM Dashboard WHERE DeveloperName LIKE 'Weekly_%']) seen.add(d.DeveloperName);
                Assert.areEqual(new Set<String>{ own.get(k) }, seen, k);
                Assert.isTrue([SELECT COUNT() FROM Dashboard WHERE DeveloperName = 'Manager_Dashboard'] == 1, k + ' must still open the Manager Dashboard');
            }
        }
        System.runAs(person('credit.head')) {
            Assert.areEqual(1, [SELECT COUNT() FROM Dashboard WHERE DeveloperName = 'Weekly_Credit_Head']);
        }
        for (String k : new List<String>{ 'credit.head', 'manager.north', 'manager.south' })
            Assert.isTrue([SELECT COUNT() FROM PermissionSetAssignment WHERE AssigneeId = :person(k).Id AND PermissionSet.PermissionsSubscribeToLightningDashboards = true] > 0, k + ' must be able to subscribe');
    }
    @IsTest static void approvalCreatesOneOperationsTaskAndOneAuditRow() {
        Loan_Application__c l = application(applicant().Id, UserInfo.getUserId(), 300000, 'Submitted');
        insert l;
        Test.startTest();
        walk(l.Id, new List<String>{ 'Document Verification', 'Credit Check', 'Pending Approval', 'Approved' });
        Test.getEventBus().deliver();
        Test.stopTest();
        Assert.areEqual(1, [SELECT COUNT() FROM Task WHERE WhatId = :l.Id], 'One task for Operations');
        Assert.areEqual(1, [SELECT COUNT() FROM Integration_Log__c WHERE Loan_Application__c = :l.Id AND Success__c = true], 'One audit row');
    }
}
