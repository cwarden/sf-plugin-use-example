public with sharing class RenewalSchedule {
	// Reported by WeekYearInDateFormat, because invoiceDate passes it to
	// formatGmt.
	private static final String INVOICE_DATE = 'dd/MM/YYYY';

	// Not reported: the week year belongs with the week number, and NOPMD
	// suppresses the PMD rules on this line.
	private static final String WEEK = 'YYYY-\'W\'ww'; // NOPMD

	// Reported by WeekYearInDateFormat: Y is the week year, so 2024-12-31
	// gives 2025-12-31.
	public static String label(Datetime renewsAt) {
		return renewsAt.format('YYYY-MM-dd');
	}

	public static String invoiceDate(Datetime invoicedAt) {
		return invoicedAt.formatGmt(INVOICE_DATE);
	}

	// Not reported: y is the calendar year, and the Y in single quotes is
	// copied to the result.
	public static String fiscalYear(Datetime at) {
		return at.format('\'FY\'yy');
	}

	public static String week(Datetime at) {
		return at.format(WEEK);
	}

	// Reported by UnusedDateMethodResult: addMonths returns a new Date, and
	// start keeps its value.
	public static Date nextRenewal(Date start) {
		start.addMonths(12);
		return start;
	}

	// Reported by UnusedDateMethodResult: the close date keeps its value.
	public static void extend(Opportunity opp) {
		opp.CloseDate.addDays(30);
	}

	// Reported by UnusedDateMethodResult: day keeps its value, so the loop
	// does not end.
	public static Integer daysUntil(Date finish) {
		Integer days = 0;
		for (Date day = Date.today(); day < finish; day.addDays(1)) {
			days++;
		}
		return days;
	}

	// Not reported: the results are used.
	public static Date renewalMonth(Date start) {
		Date next = start.addMonths(12);
		return next.toStartOfMonth();
	}
}
