//! JNI exports for `com.runharvester.node.NodeBridge`: lets the Kotlin foreground service drive the node without a
//! Flutter engine (boot, Quick Settings tile, notification actions).

#![allow(non_snake_case)]

use std::panic::{AssertUnwindSafe, catch_unwind};

use jni::{
    Env, EnvUnowned,
    errors::LogErrorAndDefault,
    objects::{JClass, JLongArray, JString},
    sys::{JNI_FALSE, jboolean},
};
use rh_node_core::{NodeConfig, NodeState, PauseReason, SecretBackend, power::PowerStatus};

use crate::singleton::{init, instance};

/// A panic must not unwind into the JVM.
fn guarded<T>(fallback: T, body: impl FnOnce() -> T) -> T {
    catch_unwind(AssertUnwindSafe(body)).unwrap_or(fallback)
}

/// Android keeps secrets in a file inside the app's private `noBackupFilesDir`.
#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_init<'local>(
    mut env: EnvUnowned<'local>,
    _class: JClass<'local>,
    data_dir: JString<'local>,
) -> jboolean {
    env.with_env(|env| -> jni::errors::Result<_> {
        let config = NodeConfig {
            secret_backend: SecretBackend::File,
            ..NodeConfig::new(data_dir.try_to_string(env)?.into())
        };

        Ok(init(config).is_ok())
    })
    .resolve::<LogErrorAndDefault>()
}

#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_start<'local>(
    _env: EnvUnowned<'local>,
    _class: JClass<'local>,
) {
    guarded((), || {
        if let Ok(node) = instance() {
            node.start();
        }
    });
}

#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_stop<'local>(
    _env: EnvUnowned<'local>,
    _class: JClass<'local>,
) {
    guarded((), || {
        if let Ok(node) = instance() {
            node.stop();
        }
    });
}

#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_setPowerStatus<'local>(
    _env: EnvUnowned<'local>,
    _class: JClass<'local>,
    on_battery: jboolean,
    metered: jboolean,
) {
    guarded((), || {
        if let Ok(node) = instance() {
            node.node.set_power_status(PowerStatus { on_battery, metered });
        }
    });
}

#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_shouldAutostart<'local>(
    _env: EnvUnowned<'local>,
    _class: JClass<'local>,
) -> jboolean {
    guarded(JNI_FALSE, || instance().is_ok_and(|node| node.should_autostart()))
}

/// The Quick Settings tile and the service only start a node of a signed-in owner.
#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_isSignedIn<'local>(
    _env: EnvUnowned<'local>,
    _class: JClass<'local>,
) -> jboolean {
    guarded(JNI_FALSE, || {
        instance().is_ok_and(|node| node.node.is_signed_in().unwrap_or(false))
    })
}

/// True when the run loop is not running (a terminal state ended it): the service has nothing left to keep alive.
#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_hasEnded<'local>(
    _env: EnvUnowned<'local>,
    _class: JClass<'local>,
) -> jboolean {
    guarded(JNI_FALSE, || instance().is_ok_and(|node| node.has_ended()))
}

/// True when the owner asked to share only while charging: then the CPU must not be held awake on battery.
#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_pausesOnBattery<'local>(
    _env: EnvUnowned<'local>,
    _class: JClass<'local>,
) -> jboolean {
    guarded(JNI_FALSE, || {
        instance().is_ok_and(|node| node.node.settings().limits.pause_on_battery)
    })
}

/// "Pause for N seconds" from the notification action.
#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_pause<'local>(
    _env: EnvUnowned<'local>,
    _class: JClass<'local>,
    seconds: jni::sys::jlong,
) {
    guarded((), || {
        if let Ok(node) = instance() {
            node.node
                .pause_for(std::time::Duration::from_secs(seconds.max(0) as u64));
        }
    });
}

#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_resume<'local>(
    _env: EnvUnowned<'local>,
    _class: JClass<'local>,
) {
    guarded((), || {
        if let Ok(node) = instance() {
            node.node.resume();
        }
    });
}

/// `[up, down]` in bytes per second, or null before `init`.
#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_currentSpeed<'local>(
    mut env: EnvUnowned<'local>,
    _class: JClass<'local>,
) -> JLongArray<'local> {
    env.with_env(|env| -> jni::errors::Result<_> {
        let Ok(node) = instance() else {
            return Ok(JLongArray::null());
        };
        let stats = node.node.stats();
        let speed = [
            stats.speed_up_bytes_per_sec as i64,
            stats.speed_down_bytes_per_sec as i64,
        ];
        let array = env.new_long_array(speed.len())?;

        array.set_region(env, 0, &speed)?;

        Ok(array)
    })
    .resolve::<LogErrorAndDefault>()
}

/// What the notification says, short and in the app's own words: `(title, detail)`.
pub(crate) fn notification_text(state: &NodeState) -> (&'static str, Option<&'static str>) {
    match state {
        NodeState::SignedOut => ("Signed out", None),
        NodeState::Connecting => ("Connecting…", None),
        NodeState::OnlinePrivate => ("Sharing", None),
        NodeState::Paused { reason } => (
            "Paused",
            Some(match reason {
                PauseReason::Manual { .. } => "Paused by you",
                PauseReason::Battery => "Not charging",
                PauseReason::Metered => "Mobile data in use",
                PauseReason::Schedule => "Outside your schedule",
                PauseReason::DailyLimit => "Daily data cap reached",
                PauseReason::MonthlyLimit => "Monthly data volume reached",
            }),
        ),
        NodeState::GatewayUnreachable { .. } => ("Can’t reach RunHarvester", Some("Retrying…")),
        NodeState::AccessRevoked => ("Access revoked", None),
        NodeState::UpdateRequired => ("Update required", Some("Update the app to keep sharing")),
        NodeState::Replaced => ("Stopped", Some("Connected from another place")),
    }
}

fn text_to_jstring<'local>(env: &mut Env<'local>, text: Option<&str>) -> jni::errors::Result<JString<'local>> {
    text.map_or(Ok(JString::null()), |text| env.new_string(text))
}

/// The notification title, or null before `init`.
#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_stateTitle<'local>(
    mut env: EnvUnowned<'local>,
    _class: JClass<'local>,
) -> JString<'local> {
    env.with_env(|env| {
        let title = instance().ok().map(|node| notification_text(&node.node.state()).0);

        text_to_jstring(env, title)
    })
    .resolve::<LogErrorAndDefault>()
}

/// Why the node is not sharing (a pause reason, an error), or null when there is nothing to add.
#[unsafe(no_mangle)]
pub extern "system" fn Java_com_runharvester_node_NodeBridge_stateDetail<'local>(
    mut env: EnvUnowned<'local>,
    _class: JClass<'local>,
) -> JString<'local> {
    env.with_env(|env| {
        let detail = instance().ok().and_then(|node| notification_text(&node.node.state()).1);

        text_to_jstring(env, detail)
    })
    .resolve::<LogErrorAndDefault>()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_notification_names_the_state_and_the_pause_reason() {
        assert_eq!(notification_text(&NodeState::OnlinePrivate), ("Sharing", None));
        assert_eq!(
            notification_text(&NodeState::Paused {
                reason: PauseReason::Battery
            }),
            ("Paused", Some("Not charging"))
        );
        assert_eq!(
            notification_text(&NodeState::Paused {
                reason: PauseReason::Manual {
                    until: chrono::Utc::now()
                }
            })
            .1,
            Some("Paused by you")
        );
    }
}
