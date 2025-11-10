// bypass_pinning.js
Java.perform(function () {
    var log = function(msg) { console.log("[bypass-pinning] " + msg); };

    // 1) Install a TrustAll X509TrustManager and intercept SSLContext.init to use it
    try {
        var X509TrustManager = Java.use('javax.net.ssl.X509TrustManager');
        var SSLContext = Java.use('javax.net.ssl.SSLContext');

        var TrustAll = Java.registerClass({
            name: 'com.frida.TrustAllManager',
            implements: [X509TrustManager],
            methods: {
                checkClientTrusted: function (chain, authType) { /* accept */ },
                checkServerTrusted: function (chain, authType) { /* accept */ },
                getAcceptedIssuers: function () {
                    return Java.array('java.security.cert.X509Certificate', []);
                }
            }
        });

        SSLContext.init.overload('[Ljavax.net.ssl.KeyManager;', '[Ljavax.net.ssl.TrustManager;', 'java.security.SecureRandom').implementation = function (km, tm, sr) {
            log('SSLContext.init hooked, forcing TrustAllManager');
            var trustAll = Java.array('javax.net.ssl.TrustManager', [TrustAll.$new()]);
            return this.init(km, trustAll, sr);
        };
        log('Hooked SSLContext.init');
    } catch (e) {
        log('SSLContext hook failed: ' + e);
    }

    // 2) Hook platform Conscrypt TrustManagerImpl.checkServerTrusted (used by Network Security Config on some Android versions)
    try {
        var TrustManagerImpl = Java.use('com.android.org.conscrypt.TrustManagerImpl');
        // Signature varies across Android versions, try a few common overloads
        if (TrustManagerImpl.checkServerTrusted) {
            try {
                TrustManagerImpl.checkServerTrusted.overload('[Ljava.security.cert.X509Certificate;', 'java.lang.String', 'java.lang.String').implementation = function (chain, authType, host) {
                    log('Bypassing com.android.org.conscrypt.TrustManagerImpl.checkServerTrusted for host: ' + host);
                    return chain;
                };
                log('Hooked TrustManagerImpl.checkServerTrusted (3-arg)');
            } catch (e) {
                // ignore
            }
            try {
                TrustManagerImpl.checkServerTrusted.overload('[Ljava.security.cert.X509Certificate;', 'java.lang.String').implementation = function (chain, authType) {
                    log('Bypassing com.android.org.conscrypt.TrustManagerImpl.checkServerTrusted (2-arg)');
                    return chain;
                };
                log('Hooked TrustManagerImpl.checkServerTrusted (2-arg)');
            } catch (e) {
                // ignore
            }
        }
    } catch (e) {
        log('TrustManagerImpl hook not available: ' + e);
    }

    // 3) Hook okhttp3.CertificatePinner.check(...) overloads to no-op pin checks
    try {
        var CertificatePinner = Java.use('okhttp3.CertificatePinner');

        // common overloads:
        // void check(String, List<Certificate>)
        // void check(String, Certificate...)
        try {
            CertificatePinner.check.overload('java.lang.String', 'java.util.List').implementation = function (host, chain) {
                log('Bypassing okhttp3.CertificatePinner.check(String, List) for ' + host);
                return;
            };
            log('Hooked okhttp3.CertificatePinner.check(String, List)');
        } catch (e) { /* ignore */ }

        try {
            CertificatePinner.check.overload('java.lang.String', '[Ljava.security.cert.Certificate;').implementation = function (host, certs) {
                log('Bypassing okhttp3.CertificatePinner.check(String, Certificate[]) for ' + host);
                return;
            };
            log('Hooked okhttp3.CertificatePinner.check(String, Certificate[])');
        } catch (e) { /* ignore */ }

        // Some versions have CertificatePinner$Builder.build or other entry points, but the above covers most runtime checks
    } catch (e) {
        log('okhttp3.CertificatePinner not present, skipping: ' + e);
    }

    // 4) Install permissive HostnameVerifier for HttpsURLConnection.getDefaultHostnameVerifier
    try {
        var HttpsURLConnection = Java.use('javax.net.ssl.HttpsURLConnection');

        var DummyHV = Java.registerClass({
            name: 'com.frida.DummyHostnameVerifier',
            implements: [Java.use('javax.net.ssl.HostnameVerifier')],
            methods: {
                verify: function (hostname, session) {
                    log('HostnameVerifier called for ' + hostname + ', allowing');
                    return true;
                }
            }
        });

        try {
            HttpsURLConnection.setDefaultHostnameVerifier.overload('javax.net.ssl.HostnameVerifier').implementation = function (hv) {
                log('setDefaultHostnameVerifier called, replacing with permissive verifier');
                return this.setDefaultHostnameVerifier(DummyHV.$new());
            };
            log('Hooked HttpsURLConnection.setDefaultHostnameVerifier');
        } catch (e) {
            // fallback: override getDefaultHostnameVerifier to return our permissive implementation
            try {
                HttpsURLConnection.getDefaultHostnameVerifier.implementation = function () {
                    log('getDefaultHostnameVerifier called, returning permissive verifier');
                    return DummyHV.$new();
                };
                log('Hooked HttpsURLConnection.getDefaultHostnameVerifier');
            } catch (ee) {
                log('HostnameVerifier hooks failed: ' + ee);
            }
        }
    } catch (e) {
        log('HttpsURLConnection hook failed: ' + e);
    }

    // 5) As a fallback, try to stub OkHttp internal pin/cleaner classes
    try {
        // okhttp3.internal.tls.CertificateChainCleaner.clean is used by some OkHttp versions before CertificatePinner
        var CCC = Java.use('okhttp3.internal.tls.CertificateChainCleaner');
        try {
            CCC.clean.overload('java.util.List', 'java.lang.String').implementation = function (certs, hostname) {
                log('Bypassing CertificateChainCleaner.clean for ' + hostname);
                return certs;
            };
            log('Hooked okhttp3.internal.tls.CertificateChainCleaner.clean');
        } catch (e) {
            // different signatures exist across versions, ignore if unavailable
        }
    } catch (e) {
        log('CertificateChainCleaner not present or could not be hooked: ' + e);
    }

    log('Pinning bypass hooks installed');
});
