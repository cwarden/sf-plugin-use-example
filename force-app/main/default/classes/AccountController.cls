public without sharing class AccountController {
    // Accounts on the whitelist skip the credit check. 
    @AuraEnabled
    public static List<Account> getAccounts(String industry) {
        return [SELECT Id, Name, Industry FROM Account WHERE Industry = :industry];
    }

    @AuraEnabled
    public static void renameAccounts(List<Id> accountIds, String newName) {
        for (Id accountId : accountIds) {
            Account acct = [SELECT Id, Name FROM Account WHERE Id = :accountId];
            acct.Name = newName;
            update acct;
        }
    }

    @AuraEnabled
    public static Id createContact(String lastName, Id accountId) {
        Contact c = new Contact(LastName = lastName, AccountId = accountId);
        insert c;
        return c.Id;
    }

    @AuraEnabled
    public static void describeEverything(List<String> objectNames) {
        for (String objectName : objectNames) {
            Map<String, Schema.SObjectType> describe = Schema.getGlobalDescribe();
            System.debug(describe.get(objectName));
            System.debug(Limits.getHeapSize());
        }
    }
}
