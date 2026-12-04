({
    refresh: function (component) {
        var total = component.get('v.total');
        if (total == null) {
            console.log('no total');
            return;
        }
        if (total > 100)
            component.set('v.summary', 'large');
        for (key in total) {
            component.set('v.summary', key);
        }
        lastRefresh = new Date();
        return parseInt(component.get('v.count'));
    }
});
