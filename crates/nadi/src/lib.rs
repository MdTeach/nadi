//! Core logic for Nadi: decoding strap data and deriving heart metrics.

pub mod capture;
mod heart_rate;
mod hrv;
mod live;
pub mod mock;
mod smoother;
mod whoop_event;
mod zones;

pub use heart_rate::{HeartRateMeasurement, SensorContact, parse_heart_rate_measurement};
pub use hrv::{HrvResult, analyze_hrv, clean_rr};
pub use live::{LiveSession, LiveSnapshot};
pub use smoother::HrSmoother;
pub use whoop_event::{BatteryEvent, parse_battery_event};
pub use zones::{
    ActivitySummary, DailyLow, HrSample, estimate_max_heart_rate, heart_rate_zone,
    resting_heart_rate, summarize_activity,
};

uniffi::setup_scaffolding!();
