trigger AccountTrigger on Account (before insert, before update) {
    for (Account acct : Trigger.new) {
        if (acct.Name == null) {
            acct.addError('Name is required');
        }
    }
}
