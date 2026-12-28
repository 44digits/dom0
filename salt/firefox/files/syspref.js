// Firefox defaults, managed by salt (firefox).
//
// These are defaults: anything changed in Firefox's settings or about:config
// wins. Safe Browsing, tracking protection (standard) and WebRTC are left as
// Firefox ships them. See policies.json for the home page, search engine, AI
// features and extensions.

// Privacy: tell websites not to sell or share my data
pref("privacy.globalprivacycontrol.enabled", true);

// Passwords and autofill
pref("signon.rememberSignons", true);
pref("signon.firefoxRelay.feature", "disabled");
pref("extensions.formautofill.creditCards.enabled", false);
pref("extensions.formautofill.addresses.enabled", false);

// HTTPS-Only Mode off
pref("dom.security.https_only_mode", false);

// DNS: always use the qube's own, never DNS over HTTPS
pref("network.trr.mode", 5);

// Blank new tabs. The home page is set in policies.json; without the first
// line a new profile, so every disposable, would open about:home instead.
pref("startup.homepage_welcome_url", "");
pref("browser.newtabpage.enabled", false);

// No VPN button on the toolbar: turns off the built-in VPN feature
pref("browser.ipProtection.enabled", false);

// Studies, experiments and the surveys that come with them
pref("app.normandy.enabled", false);
pref("app.shield.optoutstudies.enabled", false);
pref("nimbus.rollouts.enabled", false);

// Telemetry
pref("datareporting.healthreport.uploadEnabled", false);
pref("datareporting.policy.dataSubmissionEnabled", false);
pref("datareporting.usage.uploadEnabled", false);
pref("browser.discovery.enabled", false);
pref("browser.newtabpage.activity-stream.feeds.telemetry", false);
pref("browser.newtabpage.activity-stream.telemetry", false);
pref("browser.newtabpage.activity-stream.telemetry.privatePing.enabled", false);
pref("browser.search.serpEventTelemetryCategorization.enabled", false);
pref("nimbus.telemetry.targetingContextEnabled", false);
pref("toolkit.telemetry.archive.enabled", false);
pref("toolkit.telemetry.bhrPing.enabled", false);
pref("toolkit.telemetry.firstShutdownPing.enabled", false);
pref("toolkit.telemetry.newProfilePing.enabled", false);
pref("toolkit.telemetry.shutdownPingSender.enabled", false);
pref("toolkit.telemetry.unified", false);
pref("toolkit.telemetry.updatePing.enabled", false);
