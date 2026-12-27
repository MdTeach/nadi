//! Runs a mock strap through the live pipeline and prints what the screen would show.
//!
//! `cargo run -p nadi --example feed -- rest 120`
//! `cargo run -p nadi --example feed -- captures/<file>.log`

use std::{env, fs, process::ExitCode};

use nadi::{
    LiveSession,
    capture::HEART_RATE_MEASUREMENT_UUID,
    mock::{MockScenario, MockStrap},
};

const DEFAULT_SECS: f64 = 120.0;
const SEED: u64 = 1;
const USAGE: &str = "usage: feed <rest|workout|whoop4|capture.log> [seconds]";

fn main() -> ExitCode {
    let mut args = env::args().skip(1);
    let Some(source) = args.next() else {
        eprintln!("{USAGE}");
        return ExitCode::FAILURE;
    };
    let secs = match args.next().map(|arg| arg.parse::<f64>()) {
        None => DEFAULT_SECS,
        Some(Ok(secs)) => secs,
        Some(Err(_)) => {
            eprintln!("{USAGE}");
            return ExitCode::FAILURE;
        }
    };

    let strap = match source.as_str() {
        "rest" => MockStrap::simulated(MockScenario::Rest, SEED),
        "workout" => MockStrap::simulated(MockScenario::Workout, SEED),
        "whoop4" => MockStrap::simulated(MockScenario::Whoop4Standard, SEED),
        path => match fs::read_to_string(path) {
            Ok(text) => MockStrap::from_capture(text),
            Err(error) => {
                eprintln!("cannot read {path}: {error}");
                return ExitCode::FAILURE;
            }
        },
    };

    let session = LiveSession::new();
    println!(
        "{:>8}  {:>3}  {:>6}  {:>6}  {:>9}  packet",
        "secs", "bpm", "rmssd", "sdnn", "beats"
    );
    while let Some(packet) = strap.next_packet().filter(|packet| packet.at_secs <= secs) {
        if packet.characteristic != HEART_RATE_MEASUREMENT_UUID {
            continue;
        }
        let hex: String = packet
            .data
            .iter()
            .map(|byte| format!("{byte:02x}"))
            .collect();
        let Some(snapshot) = session.ingest(packet.data, packet.at_secs) else {
            println!("{:8.2}  malformed  {hex}", packet.at_secs);
            continue;
        };
        let bpm = snapshot.bpm.map_or("--".to_owned(), |bpm| bpm.to_string());
        let (rmssd, sdnn, beats) =
            snapshot
                .hrv
                .map_or(("--".to_owned(), "--".to_owned(), "--".to_owned()), |hrv| {
                    (
                        format!("{:.1}", hrv.rmssd),
                        format!("{:.1}", hrv.sdnn),
                        format!("{}/{}", hrv.beats_used, hrv.beats_seen),
                    )
                });
        println!(
            "{:8.2}  {bpm:>3}  {rmssd:>6}  {sdnn:>6}  {beats:>9}  {hex}",
            packet.at_secs
        );
    }
    ExitCode::SUCCESS
}
