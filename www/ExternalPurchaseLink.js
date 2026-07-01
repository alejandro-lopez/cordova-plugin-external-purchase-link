var exec = require('cordova/exec');

var SERVICE = 'ExternalPurchaseLink';

module.exports = {
    canOpen: function (success, error) {
        exec(success, error, SERVICE, 'canOpen', []);
    },

    open: function (url, success, error) {
        exec(success, error, SERVICE, 'open', [url]);
    }
};
