// One-time fix after PAN, income and date of birth stopped being required fields (T03).
// Salesforce then gave every profile edit access to them, so Support Agents could still see them (BR-42).
// Access to these fields comes from the LoanEase permission sets. System Administrator is left as it is.
// A new org does not need this: there the fields are never created as required.
// Run: sf apex run --file scripts/apex/remove-profile-access-to-restricted-fields.apex --target-org LoanEase --json
List<FieldPermissions> rows = [SELECT Id, Field, Parent.Profile.Name FROM FieldPermissions
    WHERE SobjectType = 'Applicant__c' AND Parent.IsOwnedByProfile = true AND Parent.Profile.Name != 'System Administrator'
    AND Field IN ('Applicant__c.PAN_Number__c', 'Applicant__c.Monthly_Income__c', 'Applicant__c.Date_of_Birth__c')];
Integer done = 0;
List<Database.DeleteResult> res = Database.delete(rows, false);
for (Integer i = 0; i < res.size(); i++) {
    if (res[i].isSuccess()) done++;
    else System.debug(LoggingLevel.ERROR, 'FLS|' + rows[i].Parent.Profile.Name + '|' + rows[i].Field + '|' + res[i].getErrors()[0].getMessage());
}
System.debug(LoggingLevel.ERROR, 'FLS|removed ' + done + ' of ' + rows.size());
