//! The process-wide runtime and node. A second `init` returns the existing instance.

use std::{
    future::Future,
    sync::{Arc, Mutex, MutexGuard, PoisonError},
};

use rh_node_core::{CancellationToken, Limits, Node, NodeConfig, settings::SETTINGS_FILE};
use tokio::{runtime::Runtime, task::JoinHandle};

use crate::signin::Pending;

const WORKER_THREADS: usize = 2;

pub struct Singleton {
    pub(crate) runtime: Runtime,
    pub(crate) node: Arc<Node>,
    pub(crate) pending: Mutex<Pending>,
    run: Mutex<Option<(CancellationToken, JoinHandle<()>)>>,
}

static INSTANCE: Mutex<Option<Arc<Singleton>>> = Mutex::new(None);

pub(crate) fn lock<T>(mutex: &Mutex<T>) -> MutexGuard<'_, T> {
    mutex.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Creates the instance on first call; later calls ignore their arguments and return the same one.
pub fn init(config: NodeConfig) -> Result<Arc<Singleton>, String> {
    let mut instance = lock(&INSTANCE);

    if let Some(existing) = instance.as_ref() {
        return Ok(Arc::clone(existing));
    }

    let created = Arc::new(Singleton::new(config)?);

    *instance = Some(Arc::clone(&created));

    Ok(created)
}

pub fn instance() -> Result<Arc<Singleton>, String> {
    lock(&INSTANCE)
        .clone()
        .ok_or_else(|| "the node is not initialised".to_owned())
}

impl Singleton {
    pub fn new(config: NodeConfig) -> Result<Self, String> {
        let first_run = !config.data_dir.join(SETTINGS_FILE).exists();
        let runtime = tokio::runtime::Builder::new_multi_thread()
            .worker_threads(WORKER_THREADS)
            .enable_all()
            .build()
            .map_err(|error| error.to_string())?;
        let node = Node::new(config).map_err(|error| error.to_string())?;

        // A phone shares only on Wi-Fi and on charge until the owner says otherwise. The file is written
        // now, so a later launch sees the owner's choice instead of these defaults.
        if first_run {
            let limits = Limits {
                pause_on_battery: true,
                pause_on_metered: true,
                ..node.settings().limits
            };

            node.set_limits(limits).map_err(|error| error.to_string())?;
        }

        Ok(Self {
            runtime,
            node: Arc::new(node),
            pending: Mutex::new(Pending::None),
            run: Mutex::new(None),
        })
    }

    /// Runs a core call on this runtime (reqwest and the tunnel need it) and flattens the join error.
    pub async fn run<T: Send + 'static>(
        &self,
        call: impl Future<Output = Result<T, String>> + Send + 'static,
    ) -> Result<T, String> {
        self.runtime
            .spawn(call)
            .await
            .map_err(|_| "internal error: the task was cancelled or panicked".to_owned())?
    }

    /// Starts the run loop unless it is already running; a loop that ended in a terminal state is restarted.
    pub fn start(&self) {
        let mut run = lock(&self.run);

        if let Some((cancel, task)) = run.as_ref()
            && !task.is_finished()
        {
            if !cancel.is_cancelled() {
                return;
            }

            // A stop()ped loop still unwinding would otherwise run next to the new one: two tunnels, one `Replaced`.
            task.abort();
        }

        let cancel = CancellationToken::new();
        let (node, token) = (Arc::clone(&self.node), cancel.clone());
        let task = self.runtime.spawn(async move {
            node.run(token).await;
        });

        *run = Some((cancel, task));
    }

    /// Keeps the task handle, so a quick `start` can make sure the old loop is gone first.
    pub fn stop(&self) {
        if let Some((cancel, _)) = lock(&self.run).as_ref() {
            cancel.cancel();
        }
    }

    /// The run loop is not running: never started, stopped, or ended on its own in a terminal state.
    pub fn has_ended(&self) -> bool {
        lock(&self.run)
            .as_ref()
            .is_none_or(|(cancel, task)| cancel.is_cancelled() || task.is_finished())
    }

    /// What `BOOT_COMPLETED` asks: only a signed-in owner who turned autostart on gets a node started.
    pub fn should_autostart(&self) -> bool {
        self.node.settings().autostart && self.node.is_signed_in().unwrap_or(false)
    }
}

#[cfg(test)]
mod tests {
    use std::{fs, path::PathBuf};

    use rh_node_core::{SecretBackend, Settings};

    use super::*;

    fn data_dir(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("rh-mobile-{name}-{}", std::process::id()));

        let _ = fs::remove_dir_all(&dir);

        dir
    }

    /// The file backend keeps tests away from the developer's real keychain.
    fn config(dir: PathBuf) -> NodeConfig {
        NodeConfig {
            secret_backend: SecretBackend::File,
            ..NodeConfig::new(dir)
        }
    }

    #[test]
    fn a_second_init_returns_the_existing_instance() {
        let first = init(config(data_dir("init-a"))).unwrap();
        let second = init(config(data_dir("init-b"))).unwrap();

        assert!(Arc::ptr_eq(&first, &second));
        assert!(Arc::ptr_eq(&first, &instance().unwrap()));
        assert!(!data_dir("init-b").exists());
    }

    #[test]
    fn a_fresh_data_dir_gets_the_phone_defaults_written() {
        let dir = data_dir("fresh");
        let singleton = Singleton::new(config(dir.clone())).unwrap();
        let limits = singleton.node.settings().limits;

        assert!(limits.pause_on_battery && limits.pause_on_metered);
        assert!(Settings::load(&dir).unwrap().limits.pause_on_metered);
        assert!(dir.join(SETTINGS_FILE).exists());
    }

    #[test]
    fn existing_settings_are_not_overwritten_by_the_defaults() {
        let dir = data_dir("existing");
        let mut owner = Settings::default();

        owner.limits.pause_on_metered = false;
        owner.limits.pause_on_battery = false;
        owner.save(&dir).unwrap();

        let singleton = Singleton::new(config(dir)).unwrap();
        let limits = singleton.node.settings().limits;

        assert!(!limits.pause_on_metered && !limits.pause_on_battery);
    }

    #[test]
    fn autostart_needs_a_signed_in_owner() {
        let singleton = Singleton::new(config(data_dir("autostart"))).unwrap();

        singleton.node.set_autostart(true).unwrap();

        assert!(!singleton.should_autostart());
    }
}
