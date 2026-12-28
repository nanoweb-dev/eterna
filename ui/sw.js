// ETERNA Service Worker: installability + Web Push notifications.

self.addEventListener('install', function() {
    self.skipWaiting();
});

self.addEventListener('activate', function(event) {
    event.waitUntil(self.clients.claim());
});

self.addEventListener('fetch', function(event) {
    // Keep fetch listener registered for PWA installability.
});

self.addEventListener('push', function(event) {
    var payload = {
        title: 'ETERNA Alert',
        body: 'New node event detected.',
        tag: '',
        url: '/?tab=moon'
    };
    if (event.data) {
        try {
            var parsed = event.data.json();
            if (parsed.title) payload.title = parsed.title;
            if (parsed.body) payload.body = parsed.body;
            if (parsed.tag) payload.tag = parsed.tag;
            if (parsed.url) payload.url = parsed.url;
            if (typeof parsed.requireInteraction === 'boolean') payload.requireInteraction = parsed.requireInteraction;
        } catch (e) {
            payload.body = event.data.text() || payload.body;
        }
    }
    var opts = {
        body: payload.body,
        icon: 'static/icons/icon-192.png?v=12',
        badge: 'static/icons/icon-96.png?v=12',
        data: { url: payload.url }
    };
    // Keep Critical/Warning banners visible until dismissed by the user.
    if (
        payload.requireInteraction === true ||
        (typeof payload.title === 'string' && (payload.title.indexOf('🔴') !== -1 || payload.title.indexOf('🟡') !== -1))
    ) {
        opts.requireInteraction = true;
    }
    // Assign a unique tag per notification so alerts queue instead of overwriting.
    if (payload.tag) {
        opts.tag = payload.tag;
    } else {
        opts.tag = 'eterna-' + Date.now() + '-' + Math.floor(Math.random() * 10000);
    }
    event.waitUntil(
        self.registration.showNotification(payload.title, opts)
    );
});

self.addEventListener('notificationclick', function(event) {
    event.notification.close();
    var targetUrl = (event.notification.data && event.notification.data.url) || '/?tab=moon';
    event.waitUntil(
        clients.matchAll({ type: 'window', includeUncontrolled: true }).then(function(list) {
            for (var i = 0; i < list.length; i++) {
                var c = list[i];
                if ('focus' in c) {
                    return c.focus();
                }
            }
            if (clients.openWindow) {
                return clients.openWindow(targetUrl);
            }
        })
    );
});
