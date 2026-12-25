# Android release
Package: com.filmcase.app. Version 3.2.0, code 30200 (verify against store's last published version before upload).
The native namespace stays com.example.filmcase to preserve MainActivity resolution.
Set these repository Actions secrets through GitHub Settings, never in source:
FILMCASE_KEYSTORE_BASE64, FILMCASE_KEY_ALIAS, FILMCASE_STORE_PASSWORD, FILMCASE_KEY_PASSWORD.
Run the manually triggered Signed Android release workflow. The job checks the supplied certificate against the expected signing identity and outputs APK and AAB. Debug CI remains separate; no standalone TV artifact is produced.
Confirm the certificate and version code match existing store listings before submitting. Existing debug installs with a different package are not in-place upgrades.


Optional app-config HTTPS links: update_url, support_url, report_url, request_url, privacy_url, terms_url, delete_account_url. Configure real pages on the server before publishing; the app never fabricates a successful submission or account deletion.
