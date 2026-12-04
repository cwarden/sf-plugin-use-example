import { LightningElement, api } from 'lwc';

export default class EslintExamples extends LightningElement {
    @api label;

    @api count;

    rename() {
        // @lwc/lwc/no-api-reassignments
        this.label = 'Renamed';
    }

    renderedCallback() {
        // @lwc/lwc/no-document-query
        const banner = document.querySelector('.banner');
        // @lwc/lwc/no-inner-html
        banner.innerHTML = this.label;
    }

    classify(value) {
        // no-debugger
        debugger;
        // use-isnan
        if (value === NaN) {
            return 'not a number';
        }
        // no-compare-neg-zero
        if (value === -0) {
            return 'negative zero';
        }
        // no-dupe-else-if
        if (value > 10) {
            return 'large';
        } else if (value > 10) {
            return 'also large';
        } else {
            // no-lonely-if
            if (value < 0) {
                return 'negative';
            }
        }
        return 'small';
    }

    get options() {
        // no-dupe-keys
        return { mode: 'list', size: this.count, mode: 'grid' };
    }

    save() {
        // no-empty on the catch block
        try {
            // no-undef
            undeclaredService.save(this.label);
        } catch (error) {}
    }
}
