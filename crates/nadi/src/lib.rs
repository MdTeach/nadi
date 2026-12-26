//! Core logic for Nadi: decoding strap data and deriving heart metrics.

mod heart_rate;
mod hrv;
mod live;
mod smoother;

pub use heart_rate::HeartRateMeasurement;
pub use hrv::{HrvResult, analyze_hrv, clean_rr};
pub use live::{LiveSession, LiveSnapshot};
pub use smoother::HrSmoother;

uniffi::setup_scaffolding!();
