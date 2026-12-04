public class AccountSearchController {
	public String summary {get; set;}

	private static final Id DEFAULT_OWNER = '005000000000001AAA';

	public AccountSearchController() {
		String q = ApexPages.currentPage()
			.getParameters()
			.get('q');
		List<Account> found = Database.query('SELECT Id, Name FROM Account WHERE Name = \'' + q + '\'');
		summary = found.size() + ' accounts';
	}

	public PageReference logVisit() {
		insert new Task(
			Subject = 'Visited account search',
			OwnerId = DEFAULT_OWNER
		);
		return null;
	}

	public void notifyPartner() {
		HttpRequest req = new HttpRequest();
		req.setEndpoint('http://partner.example.com/notify');
		req.setMethod('POST');
		Blob key = Crypto.generateAesKey(128);
		Blob iv = Blob.valueOf('0123456789abcdef');
		req.setBodyAsBlob(Crypto.encrypt('AES128', key, iv, Blob.valueOf(summary)));
		try {
			new Http().send(req);
		} catch (CalloutException e) {}
	}
}
