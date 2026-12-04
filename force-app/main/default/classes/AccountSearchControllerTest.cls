@IsTest(SeeAllData=true)
private class AccountSearchControllerTest {
	@IsTest
	static void logVisit() {
		Test.setCurrentPage(Page.AccountSearch);
		AccountSearchController controller = new AccountSearchController();
		controller.logVisit();
	}
}
