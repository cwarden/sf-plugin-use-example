/**
 * Builds invoice lines.
 * @author Someone
 * @group Builders
 */
public with sharing class InvoiceBuilder {
	public static Integer lineCount = 0;
	private String currencyCode;
	private String status;
	private List<String> lines = new List<String>();

	public String label {
		get {
			return label;
		}
		set;
	}

	public InvoiceBuilder(String currencyCode) {
		this.currencyCode = currencyCode;
	}

	/**Returns the currency code.*/
	public String getCurrencyCode() {
		return currencyCode;
	}

	/**
	 * Adds a line.
	 * @param line the line
	 * @return this builder
	 */
	public InvoiceBuilder addLine(String line) {
		this.lines.add(line);
		return this;
	}

	public InvoiceBuilder setStatus(String status) {
		this.status = status;
		return this;
	}

	public String build() {
		InvoiceBuilder draft = new InvoiceBuilder('EUR');
		draft = draft.addLine('Fee');
		draft = draft.addLine('Tax');
		String result = String.join(lines, '');
		return result;
	}

	public Boolean isBlank(String value) {
		return String.isBlank(value);
	}

	public Boolean isAccount(Object value) {
		return value instanceof Account;
	}

	public Map<String, Integer> totals() {
		Map<String, Integer> totals = new Map<String, Integer>();
		totals.put('net', 100);
		totals.put('tax', 20);
		return totals;
	}

	public Boolean isExempt(String code) {
		if (code.contains('EX') || code.contains('NT') || code.contains('ZR')) {
			return true;
		}
		return false;
	}

	public String region(String country) {
		if (country == 'DE') {
			return 'EU';
		} else if (country == 'FR') {
			return 'EU';
		} else if (country == 'US') {
			return 'NA';
		}
		return 'Other';
	}

	public Boolean validReference(String reference) {
		Pattern format = Pattern.compile('[A-Z]{3}-[0-9]{6}');
		return format.matcher(reference).matches();
	}

	public String currencyOrDefault(String code) {
		return code != null ? code : 'EUR';
	}

	public Integer nameLength(Account acct) {
		if (acct != null) {
			return acct.Name.length();
		}
		return 0;
	}

	public Boolean isLarge(Decimal amount, Boolean strict) {
		if (amount != null) {
			if (amount > 1000) {
				return true;
			}
		}
		return false;
	}

	// prettier-ignore
	public String header() {
		return 'Invoice\nCustomer\nDate';
	}

	public String separated(String a1, String a2, String a3) {
		return 'Net: ' + a1 + ', tax: ' + a2 + ', total: ' + a3;
	}

	public String withSuffix() {
		return String.join(new List<String>{ 'net;', 'tax;', 'total' }, '');
	}

	public Integer firstBlank(List<String> values) {
		Integer index = 0;
		while (index < values.size()) {
			if (String.isBlank(values[index])) {
				break;
			}
			index++;
		}
		return index;
	}

	public Integer accountNameLength(Account acct) {
		Integer size = acct.Name.length();
		return size;
	}

	public String accountKey(Account acct) {
		String name = acct.Name;
		return 'Account ' + name;
	}

	public Integer firstTaxLine() {
		Integer index = 0;
		while (true) {
			if (lines[index].startsWith('Tax')) {
				break;
			}
			index++;
		}
		return index;
	}

	public void save(List<Invoice> invoices) {
		for (Invoice inv : invoices) {
			insertLines(inv);
		}
	}

	private void insertLines(Invoice inv) {
		insert new Account(Name = inv.name);
	}

	/**
	 * Throws when the code is unknown.
	 * @param code the code
	 */
	public void check(String code) {
		if (code == null) {
			throw new IllegalArgumentException('Missing code');
		}
	}

	public String describe(
		String code
	) {
		return code.toUpperCase(
		);
	}

	public String accountName(Account Account) {
		return Account.Name;
	}



	public enum Kind {
		STANDARD
	}

	public interface PaymentCallback {
		void paid();
	}

	public class Invoice {
		public String name;
		public Invoice(String name) {
			this.name = name;
		}
	}

	public class Address {
		public String city;
	}

	public class InvoiceLine {
		public static Integer counter = 0;
		public String description;
		public void describe() {
			System.debug(description);
		}
	}

	public static class Totals {
		public Decimal net;
		public void add(Decimal amount) {
			net += amount;
		}
	}
}
