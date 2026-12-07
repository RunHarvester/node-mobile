//! Forwards a `watch` channel to a consumer, at most once per `min_interval`.

use std::time::Duration;

use tokio::sync::watch;

const LIVENESS_INTERVAL: Duration = Duration::from_secs(30);

/// `emit` returns `false` when the consumer is gone. Updates arriving within the interval are coalesced: only the
/// newest value is sent when it elapses.
pub async fn forward_throttled<T: Clone>(
    mut rx: watch::Receiver<T>,
    min_interval: Duration,
    mut emit: impl FnMut(T) -> bool,
) {
    loop {
        let value = rx.borrow_and_update().clone();

        if !emit(value) {
            return;
        }

        tokio::time::sleep(min_interval).await;

        // A value that rarely changes would park this task (and the consumer's sink) forever after the consumer
        // left; re-sending the current value now and then lets `emit` notice.
        if let Ok(Err(_)) = tokio::time::timeout(LIVENESS_INTERVAL, rx.changed()).await {
            return;
        }
    }
}

#[cfg(test)]
mod tests {
    use std::sync::{Arc, Mutex};

    use super::*;

    #[tokio::test(start_paused = true)]
    async fn sends_at_most_one_update_per_interval_and_always_the_newest() {
        let (tx, rx) = watch::channel(0u32);
        let seen = Arc::new(Mutex::new(Vec::new()));
        let sink = Arc::clone(&seen);
        let task = tokio::spawn(forward_throttled(rx, Duration::from_millis(500), move |value| {
            sink.lock().unwrap().push(value);
            true
        }));

        for value in 1..=20 {
            tx.send(value).unwrap();
            tokio::time::sleep(Duration::from_millis(100)).await;
        }

        drop(tx);
        task.await.unwrap();

        let seen = seen.lock().unwrap();

        // 2 s of updates every 100 ms: about one emission per 500 ms, not twenty.
        assert!((3..=6).contains(&seen.len()), "{seen:?}");
        assert!(seen.windows(2).all(|pair| pair[0] < pair[1]), "{seen:?}");
        assert!(*seen.last().unwrap() >= 15, "{seen:?}");
    }

    #[tokio::test(start_paused = true)]
    async fn stops_when_the_consumer_is_gone() {
        let (_tx, rx) = watch::channel(0u32);

        forward_throttled(rx, Duration::from_millis(500), |_| false).await;
    }
}
