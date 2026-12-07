//! The API Dart sees (`flutter_rust_bridge`). Plain data types mirror the core's; every call goes through the
//! process-wide node, so the Flutter UI and the Android service always talk about the same instance.

use std::{sync::Arc, time::Duration};

use chrono::{NaiveTime, Timelike, Weekday};
use rh_node_core::{
    AccessEntry, AccessStatus, AccountInfo, ExitAddress, Limits, NodeConfig, NodeState, NodeStats, PauseReason,
    ScheduleWindow, SecretBackend, Settings,
};

pub use crate::signin::{SignInMode, SignInStart};
use crate::{
    frb_generated::StreamSink,
    singleton::{self, instance},
    stream::forward_throttled,
};

/// The stats stream never runs faster than this (about 2 Hz).
const STATS_INTERVAL: Duration = Duration::from_millis(500);
const MINUTES_PER_DAY: u32 = 24 * 60;

pub enum SecretStorage {
    /// The OS keychain when it answers (iOS), otherwise the owner-only file.
    Auto,
    /// Always the owner-only file (Android).
    File,
}

/// Flat on purpose: plain enums and structs need no code generator on the Dart side.
pub enum StatusKind {
    SignedOut,
    Connecting,
    OnlinePrivate,
    Paused,
    GatewayUnreachable,
    AccessRevoked,
    UpdateRequired,
    Replaced,
}

pub enum PauseKind {
    Manual,
    Battery,
    Metered,
    Schedule,
    DailyLimit,
    MonthlyLimit,
}

pub struct NodeStatus {
    pub kind: StatusKind,
    /// Set for [`StatusKind::Paused`].
    pub pause: Option<PauseKind>,
    /// Set for a manual pause: when it ends.
    pub pause_until_unix_ms: Option<i64>,
    /// Set for [`StatusKind::GatewayUnreachable`].
    pub attempt: u32,
    pub retry_at_unix_ms: Option<i64>,
}

pub struct StatsView {
    pub speed_up_bytes_per_sec: u64,
    pub speed_down_bytes_per_sec: u64,
    pub bytes_today_up: u64,
    pub bytes_today_down: u64,
    pub sessions_today: u64,
    pub active_sessions: u64,
    /// Bytes in both directions per local hour of today, 24 entries.
    pub hourly_bytes: Vec<u64>,
    /// Local time as `YYYY-MM-DDTHH:MM:SS` (no zone).
    pub last_session_at: Option<String>,
}

/// A weekly window in local time; `end_minute <= start_minute` runs past midnight.
pub struct ScheduleView {
    /// 0 = Monday … 6 = Sunday; empty means every day.
    pub days: Vec<u8>,
    pub start_minute: u32,
    pub end_minute: u32,
}

pub struct LimitsView {
    pub max_bytes_per_sec: Option<u64>,
    pub daily_cap_bytes: Option<u64>,
    pub schedule: Vec<ScheduleView>,
    pub pause_on_battery: bool,
    pub pause_on_metered: bool,
    /// Megabits per second the node uploads; 0 removes the limit.
    pub upload_limit_mbps: u32,
    pub monthly_limit_gb: Option<u32>,
    pub allow_udp: bool,
    /// Kept as stored: the app has no switch for it, but saving other limits must not reset it.
    pub allow_local_network: bool,
}

pub struct SettingsView {
    pub node_name: Option<String>,
    pub autostart: bool,
    pub limits: LimitsView,
}

pub struct AccountView {
    pub user_id: u64,
    pub email: String,
}

pub struct AccessView {
    pub user_id: u64,
    pub email_masked: Option<String>,
    /// `false` while the invitee has not confirmed on the website.
    pub active: bool,
}

pub struct ExitView {
    pub ip: String,
    /// ISO 3166 alpha-2.
    pub country: Option<String>,
}

/// Creates the process-wide node on the first call and returns at once on later ones.
pub async fn init(data_dir: String, secrets: SecretStorage) -> Result<(), String> {
    let config = NodeConfig {
        secret_backend: match secrets {
            SecretStorage::Auto => SecretBackend::Auto,
            SecretStorage::File => SecretBackend::File,
        },
        ..NodeConfig::new(data_dir.into())
    };

    singleton::init(config).map(|_| ())
}

pub async fn current_status() -> Result<NodeStatus, String> {
    Ok(instance()?.node.state().into())
}

pub async fn current_stats() -> Result<StatsView, String> {
    Ok(instance()?.node.stats().into())
}

pub async fn settings() -> Result<SettingsView, String> {
    Ok(instance()?.node.settings().into())
}

pub async fn set_limits(limits: LimitsView) -> Result<(), String> {
    let limits = Limits::try_from(limits)?;

    instance()?.node.set_limits(limits).map_err(|error| error.to_string())
}

/// Starts the run loop in this process. Android never calls this: its foreground service owns the loop;
/// on iOS the app itself runs it while it is on screen.
pub async fn start_node() -> Result<(), String> {
    instance()?.start();

    Ok(())
}

pub async fn stop_node() -> Result<(), String> {
    instance()?.stop();

    Ok(())
}

pub async fn pause_for(seconds: u64) -> Result<(), String> {
    instance()?.node.pause_for(Duration::from_secs(seconds));

    Ok(())
}

pub async fn resume() -> Result<(), String> {
    instance()?.node.resume();

    Ok(())
}

pub async fn set_autostart(enabled: bool) -> Result<(), String> {
    instance()?
        .node
        .set_autostart(enabled)
        .map_err(|error| error.to_string())
}

pub async fn rename(name: String) -> Result<(), String> {
    let node = instance()?;
    let target = Arc::clone(&node.node);

    node.run(async move { target.rename(&name).await.map_err(|error| error.to_string()) })
        .await
}

pub async fn account() -> Result<Option<AccountView>, String> {
    Ok(instance()?.node.account().map(AccountView::from))
}

pub async fn list_access() -> Result<Vec<AccessView>, String> {
    let node = instance()?;
    let target = Arc::clone(&node.node);
    let entries = node
        .run(async move { target.list_access().await.map_err(|error| error.to_string()) })
        .await?;

    Ok(entries.into_iter().map(AccessView::from).collect())
}

/// `account` is an e-mail or a numeric account id.
pub async fn invite(account: String) -> Result<(), String> {
    let node = instance()?;
    let target = Arc::clone(&node.node);

    node.run(async move { target.invite(&account).await.map_err(|error| error.to_string()) })
        .await
}

pub async fn remove_access(user_id: u64) -> Result<(), String> {
    let node = instance()?;
    let target = Arc::clone(&node.node);

    node.run(async move { target.remove_access(user_id).await.map_err(|error| error.to_string()) })
        .await
}

/// The address websites see when traffic leaves through this phone, and its country.
pub async fn exit_address() -> Result<ExitView, String> {
    instance()?
        .run(async { rh_node_core::exit_address().await.map_err(|error| error.to_string()) })
        .await
        .map(ExitView::from)
}

pub async fn sign_out() -> Result<(), String> {
    let node = instance()?;
    let target = Arc::clone(&node.node);

    node.run(async move { target.sign_out().await.map_err(|error| error.to_string()) })
        .await
}

/// Step one of sign-in: the URL to open in the browser and which way it returns (see [`SignInMode`]).
pub async fn begin_sign_in() -> Result<SignInStart, String> {
    let node = instance()?;
    let target = Arc::clone(&node);

    node.run(async move { target.begin_sign_in().await }).await
}

/// Step two for [`SignInMode::DeepLink`]: the URI the browser returned to the app.
pub async fn complete_deep_link(uri: String) -> Result<(), String> {
    let node = instance()?;
    let target = Arc::clone(&node);

    node.run(async move { target.complete_deep_link(&uri).await }).await
}

/// Step two for [`SignInMode::Loopback`]: resolves when the browser came back and the sign-in finished.
pub async fn finish_loopback_sign_in() -> Result<(), String> {
    let node = instance()?;
    let target = Arc::clone(&node);

    node.run(async move { target.finish_loopback_sign_in().await }).await
}

pub async fn cancel_sign_in() -> Result<(), String> {
    instance()?.cancel_sign_in();

    Ok(())
}

impl From<NodeState> for NodeStatus {
    fn from(state: NodeState) -> Self {
        let plain = |kind| Self {
            kind,
            pause: None,
            pause_until_unix_ms: None,
            attempt: 0,
            retry_at_unix_ms: None,
        };

        match state {
            NodeState::SignedOut => plain(StatusKind::SignedOut),
            NodeState::Connecting => plain(StatusKind::Connecting),
            NodeState::OnlinePrivate => plain(StatusKind::OnlinePrivate),
            NodeState::Paused { reason } => Self {
                pause: Some(PauseKind::from(reason)),
                pause_until_unix_ms: match reason {
                    PauseReason::Manual { until } => Some(until.timestamp_millis()),
                    _ => None,
                },
                ..plain(StatusKind::Paused)
            },
            NodeState::GatewayUnreachable { attempt, retry_at } => Self {
                attempt,
                retry_at_unix_ms: Some(retry_at.timestamp_millis()),
                ..plain(StatusKind::GatewayUnreachable)
            },
            NodeState::AccessRevoked => plain(StatusKind::AccessRevoked),
            NodeState::UpdateRequired => plain(StatusKind::UpdateRequired),
            NodeState::Replaced => plain(StatusKind::Replaced),
        }
    }
}

impl From<PauseReason> for PauseKind {
    fn from(reason: PauseReason) -> Self {
        match reason {
            PauseReason::Manual { .. } => Self::Manual,
            PauseReason::Battery => Self::Battery,
            PauseReason::Metered => Self::Metered,
            PauseReason::Schedule => Self::Schedule,
            PauseReason::DailyLimit => Self::DailyLimit,
            PauseReason::MonthlyLimit => Self::MonthlyLimit,
        }
    }
}

impl From<NodeStats> for StatsView {
    fn from(stats: NodeStats) -> Self {
        Self {
            speed_up_bytes_per_sec: stats.speed_up_bytes_per_sec,
            speed_down_bytes_per_sec: stats.speed_down_bytes_per_sec,
            bytes_today_up: stats.bytes_today_up,
            bytes_today_down: stats.bytes_today_down,
            sessions_today: stats.sessions_today,
            active_sessions: stats.active_sessions,
            hourly_bytes: stats.hourly_bytes.to_vec(),
            last_session_at: stats
                .last_session_at
                .map(|at| at.format("%Y-%m-%dT%H:%M:%S").to_string()),
        }
    }
}

impl From<Settings> for SettingsView {
    fn from(settings: Settings) -> Self {
        Self {
            node_name: settings.node_name,
            autostart: settings.autostart,
            limits: settings.limits.into(),
        }
    }
}

impl From<Limits> for LimitsView {
    fn from(limits: Limits) -> Self {
        Self {
            max_bytes_per_sec: limits.max_bytes_per_sec,
            daily_cap_bytes: limits.daily_cap_bytes,
            schedule: limits.schedule.into_iter().map(ScheduleView::from).collect(),
            pause_on_battery: limits.pause_on_battery,
            pause_on_metered: limits.pause_on_metered,
            upload_limit_mbps: limits.upload_limit_mbps,
            monthly_limit_gb: limits.monthly_limit_gb,
            allow_udp: limits.allow_udp,
            allow_local_network: limits.allow_local_network,
        }
    }
}

impl From<ScheduleWindow> for ScheduleView {
    fn from(window: ScheduleWindow) -> Self {
        let minutes = |time: NaiveTime| time.hour() * 60 + time.minute();

        Self {
            days: window.days.iter().map(|day| day.num_days_from_monday() as u8).collect(),
            start_minute: minutes(window.start),
            end_minute: minutes(window.end),
        }
    }
}

impl TryFrom<LimitsView> for Limits {
    type Error = String;

    fn try_from(view: LimitsView) -> Result<Self, String> {
        let time = |minute: u32| {
            let minute = minute % MINUTES_PER_DAY;

            NaiveTime::from_hms_opt(minute / 60, minute % 60, 0).ok_or_else(|| "invalid schedule time".to_owned())
        };
        let schedule = view
            .schedule
            .into_iter()
            .map(|window| {
                Ok(ScheduleWindow {
                    days: window
                        .days
                        .into_iter()
                        .map(|day| Weekday::try_from(day).map_err(|_| "invalid schedule day".to_owned()))
                        .collect::<Result<_, String>>()?,
                    start: time(window.start_minute)?,
                    end: time(window.end_minute)?,
                })
            })
            .collect::<Result<_, String>>()?;

        Ok(Self {
            max_bytes_per_sec: view.max_bytes_per_sec,
            daily_cap_bytes: view.daily_cap_bytes,
            schedule,
            pause_on_battery: view.pause_on_battery,
            pause_on_metered: view.pause_on_metered,
            upload_limit_mbps: view.upload_limit_mbps,
            monthly_limit_gb: view.monthly_limit_gb,
            allow_udp: view.allow_udp,
            allow_local_network: view.allow_local_network,
        })
    }
}

impl From<AccountInfo> for AccountView {
    fn from(account: AccountInfo) -> Self {
        Self {
            user_id: account.user_id,
            email: account.email,
        }
    }
}

impl From<AccessEntry> for AccessView {
    fn from(entry: AccessEntry) -> Self {
        Self {
            user_id: entry.user_id,
            email_masked: entry.email_masked,
            active: entry.status == AccessStatus::Active,
        }
    }
}

impl From<ExitAddress> for ExitView {
    fn from(address: ExitAddress) -> Self {
        Self {
            ip: address.ip,
            country: address.country,
        }
    }
}

/// Pushes the status to Dart now and on every change, until Dart cancels the subscription.
pub async fn status_stream(sink: StreamSink<NodeStatus>) -> Result<(), String> {
    let node = instance()?;
    let updates = node.node.subscribe_state();

    node.runtime
        .spawn(forward_throttled(updates, Duration::ZERO, move |state| {
            sink.add(state.into()).is_ok()
        }));

    Ok(())
}

/// Pushes stats to Dart, at most once per 500 ms, until Dart cancels the subscription.
pub async fn stats_stream(sink: StreamSink<StatsView>) -> Result<(), String> {
    let node = instance()?;
    let updates = node.node.subscribe_stats();

    node.runtime
        .spawn(forward_throttled(updates, STATS_INTERVAL, move |stats| {
            sink.add(stats.into()).is_ok()
        }));

    Ok(())
}

#[cfg(test)]
mod tests {
    use rh_node_core::Limits;

    use super::*;

    #[test]
    fn limits_survive_a_round_trip_through_the_view() {
        let limits = Limits {
            max_bytes_per_sec: Some(1_000_000),
            daily_cap_bytes: Some(5_000_000_000),
            schedule: vec![ScheduleWindow {
                days: vec![Weekday::Mon, Weekday::Sun],
                start: NaiveTime::from_hms_opt(22, 30, 0).unwrap(),
                end: NaiveTime::from_hms_opt(6, 0, 0).unwrap(),
            }],
            pause_on_battery: false,
            pause_on_metered: true,
            upload_limit_mbps: 5,
            monthly_limit_gb: Some(300),
            allow_udp: false,
            allow_local_network: true,
        };

        let view = LimitsView::from(limits.clone());

        assert_eq!(view.schedule[0].days, vec![0, 6]);
        assert_eq!(
            (view.schedule[0].start_minute, view.schedule[0].end_minute),
            (1350, 360)
        );
        assert_eq!(Limits::try_from(view).unwrap(), limits);
    }

    #[test]
    fn a_bad_weekday_is_refused() {
        let mut view = LimitsView::from(Limits::default());

        view.schedule.push(ScheduleView {
            days: vec![7],
            start_minute: 0,
            end_minute: 60,
        });

        assert!(Limits::try_from(view).is_err());
    }

    #[test]
    fn states_flatten_to_a_kind_with_their_details() {
        let until = chrono::Utc::now();
        let paused = NodeStatus::from(NodeState::Paused {
            reason: PauseReason::Manual { until },
        });

        assert!(matches!(paused.kind, StatusKind::Paused));
        assert!(matches!(paused.pause, Some(PauseKind::Manual)));
        assert_eq!(paused.pause_until_unix_ms, Some(until.timestamp_millis()));

        let battery = NodeStatus::from(NodeState::Paused {
            reason: PauseReason::Battery,
        });

        assert!(matches!(battery.pause, Some(PauseKind::Battery)));
        assert_eq!(battery.pause_until_unix_ms, None);
        assert!(matches!(
            NodeStatus::from(NodeState::SignedOut).kind,
            StatusKind::SignedOut
        ));
    }
}
