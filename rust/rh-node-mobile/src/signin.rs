//! Sign-in on a phone: the private-use deep link when the server accepts it, the loopback listener otherwise.

use std::time::Duration;

use rh_node_core::{
    NodeConfig,
    oauth::{AuthorizationRequest, CLIENT_ID},
};
use tokio::{sync::oneshot, task::JoinHandle};
use url::Url;

use crate::singleton::{Singleton, lock};

/// Registered redirect of the mobile app (RFC 8252 section 7.1); the server accepts exactly this URI.
pub const MOBILE_REDIRECT_URI: &str = "com.runharvester.node:/callback";

const VALIDATE_PATH: &str = "/api/v1/node-auth/validate";
const VALIDATE_TIMEOUT: Duration = Duration::from_secs(5);

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SignInMode {
    /// Open the URL; the browser returns through `com.runharvester.node:/callback`, pass it to `complete_deep_link`.
    DeepLink,
    /// Open the URL; Rust waits for the browser on 127.0.0.1, then `finish_loopback_sign_in` reports the outcome.
    Loopback,
}

#[derive(Debug, Clone)]
pub struct SignInStart {
    pub url: String,
    pub mode: SignInMode,
}

pub(crate) enum Pending {
    None,
    DeepLink(AuthorizationRequest),
    Loopback(JoinHandle<rh_node_core::Result<()>>),
}

impl Singleton {
    pub(crate) async fn begin_sign_in(&self) -> Result<SignInStart, String> {
        self.cancel_sign_in();

        let config = self.node.config();

        if deep_link_accepted(config).await {
            let request = AuthorizationRequest::new(config, MOBILE_REDIRECT_URI.to_owned());
            let url = request.url.clone();

            *lock(&self.pending) = Pending::DeepLink(request);

            return Ok(SignInStart {
                url,
                mode: SignInMode::DeepLink,
            });
        }

        let (url_tx, url_rx) = oneshot::channel();
        let node = std::sync::Arc::clone(&self.node);
        let task = tokio::spawn(async move {
            node.sign_in_with_browser(move |url| {
                let _ = url_tx.send(url.to_owned());
            })
            .await
        });

        match url_rx.await {
            Ok(url) => {
                *lock(&self.pending) = Pending::Loopback(task);

                Ok(SignInStart {
                    url,
                    mode: SignInMode::Loopback,
                })
            }
            // The listener could not start: the task ended without ever showing a URL, and says why.
            Err(_) => Err(match task.await {
                Ok(Err(error)) => error.to_string(),
                _ => "sign-in could not start".to_owned(),
            }),
        }
    }

    /// Takes the redirect the browser sent back. A link without our `state` is ignored and the sign-in keeps waiting: any
    /// app or web page can open the scheme, and Android replays the link that launched the app.
    pub(crate) async fn complete_deep_link(&self, uri: &str) -> Result<(), String> {
        let (request, code) = {
            let mut pending = lock(&self.pending);

            match std::mem::replace(&mut *pending, Pending::None) {
                Pending::DeepLink(request) => match callback_code(uri, &request) {
                    Some(code) => (request, code?),
                    None => {
                        *pending = Pending::DeepLink(request);

                        return Ok(());
                    }
                },
                other => {
                    *pending = other;

                    return Err("no sign-in is waiting for a link".to_owned());
                }
            }
        };

        self.node
            .finish_sign_in(&request, &code)
            .await
            .map_err(|error| error.to_string())
    }

    /// Waits for the loopback browser sign-in started by `begin_sign_in`.
    // shortcut: once taken, the wait cannot be aborted by `cancel_sign_in`; the listener times out on its own.
    pub(crate) async fn finish_loopback_sign_in(&self) -> Result<(), String> {
        let pending = std::mem::replace(&mut *lock(&self.pending), Pending::None);
        let Pending::Loopback(task) = pending else {
            *lock(&self.pending) = pending;

            return Err("no browser sign-in is in progress".to_owned());
        };

        task.await
            .map_err(|_| "sign-in was cancelled".to_owned())?
            .map_err(|error| error.to_string())
    }

    pub(crate) fn cancel_sign_in(&self) {
        if let Pending::Loopback(task) = std::mem::replace(&mut *lock(&self.pending), Pending::None) {
            task.abort();
        }
    }
}

/// Asks the server whether it accepts the deep-link redirect. Any doubt (old server, no network, an answer other than
/// success) means "no": the loopback flow works against every server.
async fn deep_link_accepted(config: &NodeConfig) -> bool {
    let Ok(client) = reqwest::Client::builder().timeout(VALIDATE_TIMEOUT).build() else {
        return false;
    };

    client
        .post(config.api(VALIDATE_PATH))
        .json(&serde_json::json!({ "redirect_uri": MOBILE_REDIRECT_URI, "client_id": CLIENT_ID }))
        .send()
        .await
        .is_ok_and(|response| response.status().is_success())
}

/// The authorization code from the deep link, or why there is none; `None` when it is not our redirect or does not carry
/// our `state`.
fn callback_code(uri: &str, request: &AuthorizationRequest) -> Option<Result<String, String>> {
    let link = Url::parse(uri).ok()?;
    let expected = Url::parse(&request.redirect_uri).ok()?;

    if link.scheme() != expected.scheme() || link.host_str().is_some() || link.path() != expected.path() {
        return None;
    }

    let code = request.callback(link.query().unwrap_or_default())?;

    Some(code.map_err(|error| error.to_string()))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn request() -> AuthorizationRequest {
        AuthorizationRequest::new(&NodeConfig::new(".".into()), MOBILE_REDIRECT_URI.to_owned())
    }

    fn link(query: &str) -> String {
        format!("{MOBILE_REDIRECT_URI}?{query}")
    }

    #[test]
    fn accepts_the_code_that_carries_our_state() {
        let request = request();

        assert_eq!(
            callback_code(&link(&format!("code=abc&state={}", request.state)), &request),
            Some(Ok("abc".to_owned()))
        );
    }

    #[test]
    fn rejects_a_foreign_or_missing_state() {
        let request = request();

        assert!(callback_code(&link("code=abc&state=forged"), &request).is_none());
        assert!(callback_code(&link("code=abc"), &request).is_none());
    }

    /// Any app or web page can open the redirect scheme, and Android replays the link that launched the app: neither may
    /// end the sign-in that is waiting for its own link.
    #[test]
    fn a_foreign_link_leaves_the_pending_sign_in_alone() {
        let dir = std::env::temp_dir().join(format!("rh-mobile-foreign-link-{}", std::process::id()));
        let singleton = Singleton::new(NodeConfig {
            secret_backend: rh_node_core::SecretBackend::File,
            ..NodeConfig::new(dir)
        })
        .unwrap();

        *lock(&singleton.pending) = Pending::DeepLink(request());

        for uri in [link("code=abc&state=forged"), "com.runharvester.node:/other".to_owned()] {
            assert_eq!(singleton.runtime.block_on(singleton.complete_deep_link(&uri)), Ok(()));
            assert!(matches!(*lock(&singleton.pending), Pending::DeepLink(_)));
        }
    }

    #[test]
    fn rejects_other_links_errors_and_empty_codes() {
        let request = request();
        let state = &request.state;

        assert!(
            callback_code(
                &format!("com.runharvester.node:/other?code=abc&state={state}"),
                &request
            )
            .is_none()
        );
        assert!(
            callback_code(
                &format!("com.runharvester.node://host/callback?code=abc&state={state}"),
                &request
            )
            .is_none()
        );
        assert!(
            callback_code(
                &format!("https://evil.example/callback?code=abc&state={state}"),
                &request
            )
            .is_none()
        );
        assert!(
            callback_code(&link(&format!("error=access_denied&state={state}")), &request)
                .unwrap()
                .is_err()
        );
        assert!(
            callback_code(&link(&format!("code=&state={state}")), &request)
                .unwrap()
                .is_err()
        );
        assert!(callback_code("not a link", &request).is_none());
    }
}
