// Creates the six LoanEase demo users with their role, manager, permission sets and public groups (Admin Setup PDF, section 7).
// Safe to run again: existing users are kept, and only missing pieces are added.
// Every user gets the email address of the person who runs the script. No passwords are set: use Login next to the user in Setup.
// Run: sf apex run --file scripts/apex/create-demo-users.apex --target-org LoanEase --json
Boolean REHEARSE = false; // true: undo everything at the end

Savepoint sp = Database.setSavepoint();
String suffix = '@' + UserInfo.getOrganizationId().toLowerCase() + '.loanease.demo';
// key => first name, last name, role, profile, permission sets or groups, public group, manager key
// Only two full Salesforce licences are free. They go to the people who edit Cases: Support and the North Branch Manager.
Map<String, List<String>> people = new Map<String, List<String>>{
    'credit.head'   => new List<String>{ 'Meera', 'Nair (demo)', 'Credit_Head', 'Standard Platform User', 'Loan_Approver', 'Credit_Head_Group', null },
    'manager.north' => new List<String>{ 'Arjun', 'Mehta (demo)', 'Branch_Manager_North', 'Minimum Access - Salesforce', 'Branch_Manager_PSG,Complaint_Escalation', null, 'credit.head' },
    'manager.south' => new List<String>{ 'Divya', 'Menon (demo)', 'Branch_Manager_South', 'Standard Platform User', 'Branch_Manager_PSG', null, 'credit.head' },
    'officer.north' => new List<String>{ 'Priya', 'Sharma (demo)', 'Loan_Officer_North', 'Standard Platform User', 'Loan_Officer', 'Loan_Officers_Group', 'manager.north' },
    'operations'    => new List<String>{ 'Kiran', 'Das (demo)', 'Operations', 'Standard Platform User', 'Disbursement_Ops', 'Operations_Group', 'credit.head' },
    'support'       => new List<String>{ 'Sana', 'Khan (demo)', 'Support_Agent', 'Minimum Access - Salesforce', 'Support_Agent', 'Support_Agents_Group', 'credit.head' }
};
Map<String, Id> roles = new Map<String, Id>(), profiles = new Map<String, Id>(), sets = new Map<String, Id>(), psgs = new Map<String, Id>(), groups = new Map<String, Id>(), users = new Map<String, Id>();
for (UserRole r : [SELECT Id, DeveloperName FROM UserRole]) roles.put(r.DeveloperName, r.Id);
for (Profile p : [SELECT Id, Name FROM Profile]) profiles.put(p.Name, p.Id);
for (PermissionSet p : [SELECT Id, Name FROM PermissionSet WHERE IsOwnedByProfile = false AND Type != 'Group']) sets.put(p.Name, p.Id);
for (PermissionSetGroup p : [SELECT Id, DeveloperName FROM PermissionSetGroup]) psgs.put(p.DeveloperName, p.Id);
for (Group g : [SELECT Id, DeveloperName FROM Group WHERE Type = 'Regular']) groups.put(g.DeveloperName, g.Id);
String mail = [SELECT Email FROM User WHERE Id = :UserInfo.getUserId()].Email;
for (User u : [SELECT Id, Username FROM User WHERE Username LIKE :('%' + suffix)]) users.put(u.Username.substringBefore('@'), u.Id);

// Managers come before the people who report to them.
for (String k : new List<String>{ 'credit.head', 'manager.north', 'manager.south', 'officer.north', 'operations', 'support' }) {
    List<String> p = people.get(k);
    if (!users.containsKey(k)) {
        User u = new User(FirstName = p[0], LastName = p[1], Username = k + suffix, Email = mail, Alias = k.left(8).replace('.', ''),
            CommunityNickname = k + '.' + UserInfo.getOrganizationId(), UserRoleId = roles.get(p[2]), ProfileId = profiles.get(p[3]),
            ManagerId = p[6] == null ? null : users.get(p[6]), TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US',
            UserPermissionsSFContentUser = false); // the org has no free Content licences, and LoanEase does not need them
        Database.SaveResult r = Database.insert(u, false);
        System.debug(LoggingLevel.ERROR, 'USR|' + k + '|user|' + (r.isSuccess() ? 'created' : String.valueOf(r.getErrors())));
        if (!r.isSuccess()) continue;
        users.put(k, u.Id);
    } else System.debug(LoggingLevel.ERROR, 'USR|' + k + '|user|already there');
    Id uid = users.get(k);
    for (String setName : p[4].split(',')) {
        Boolean isGroup = psgs.containsKey(setName);
        Id setId = isGroup ? psgs.get(setName) : sets.get(setName);
        if ([SELECT COUNT() FROM PermissionSetAssignment WHERE AssigneeId = :uid AND (PermissionSetId = :setId OR PermissionSetGroupId = :setId)] > 0) continue;
        PermissionSetAssignment a = new PermissionSetAssignment(AssigneeId = uid);
        if (isGroup) a.PermissionSetGroupId = setId; else a.PermissionSetId = setId;
        Database.SaveResult r = Database.insert(a, false);
        System.debug(LoggingLevel.ERROR, 'USR|' + k + '|' + setName + '|' + (r.isSuccess() ? 'assigned' : r.getErrors()[0].getMessage()));
    }
    if (p[5] != null && [SELECT COUNT() FROM GroupMember WHERE GroupId = :groups.get(p[5]) AND UserOrGroupId = :uid] == 0) {
        Database.SaveResult r = Database.insert(new GroupMember(GroupId = groups.get(p[5]), UserOrGroupId = uid), false);
        System.debug(LoggingLevel.ERROR, 'USR|' + k + '|' + p[5] + '|' + (r.isSuccess() ? 'added' : r.getErrors()[0].getMessage()));
    }
}
if (REHEARSE) { Database.rollback(sp); System.debug(LoggingLevel.ERROR, 'USR|-|rehearsal|rolled back'); }
