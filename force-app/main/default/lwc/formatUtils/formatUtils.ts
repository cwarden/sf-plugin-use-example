export interface Amount {
    value: number;
    currency: string;
}

export function formatAmount(amount: Amount): string {
    // no-debugger
    debugger;
    // use-isnan
    if (amount.value === NaN) {
        return '';
    }
    const options = { style: 'currency', currency: amount.currency };
    return new Intl.NumberFormat('en-US', options as Intl.NumberFormatOptions).format(amount.value);
}

export async function loadRates(): Promise<void> {
    // no-empty on the catch block
    try {
        await fetch('/rates');
    } catch (error) {}
}

export function refresh(): void {
    // @typescript-eslint/no-floating-promises, a rule that needs type information
    loadRates();
}
