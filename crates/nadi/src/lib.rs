//! Core logic for Nadi: decoding strap data and deriving heart metrics.

pub mod capture;
mod heart_rate;
mod hrv;
mod live;
pub mod mock;
mod smoother;

pub use heart_rate::{HeartRateMeasurement, SensorContact, parse_heart_rate_measurement};
pub use hrv::{HrvResult, analyze_hrv, clean_rr};
pub use live::{LiveSession, LiveSnapshot};
pub use smoother::HrSmoother;

uniffi::setup_scaffolding!();
