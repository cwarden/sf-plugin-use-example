import { LightningElement, wire } from 'lwc';
import getAccounts from '@salesforce/apex/SecureAccountService.getAccounts';

export default class AccountList extends LightningElement {
    @wire(getAccounts) accounts;

    get hasAccounts() {
        return this.accounts && this.accounts.data && this.accounts.data.length > 0;
    }
}
