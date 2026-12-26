//! Summarises a capture file recorded by the app.
//!
//! `cargo run -p nadi --example analyze_capture -- <capture.log>`

use std::{env, fs, process::ExitCode};

use nadi::capture::{CaptureRecord, summarize_heart_rate};

fn main() -> ExitCode {
    let Some(path) = env::args().nth(1) else {
        eprintln!("usage: analyze_capture <capture.log>");
        return ExitCode::FAILURE;
    };
    let text = match fs::read_to_string(&path) {
        Ok(text) => text,
        Err(error) => {
            eprintln!("cannot read {path}: {error}");
            return ExitCode::FAILURE;
        }
    };

    let lines: Vec<&str> = text.lines().filter(|line| !line.is_empty()).collect();
    let records: Vec<CaptureRecord> = lines
        .iter()
        .filter_map(|line| CaptureRecord::parse_line(line))
        .collect();
    let summary = summarize_heart_rate(&records);

    println!("lines                 {}", lines.len());
    println!("unparseable lines     {}", lines.len() - records.len());
    println!("heart-rate packets    {}", summary.packets);
    println!("malformed packets     {}", summary.malformed);
    println!("duration              {:.1} s", summary.duration_secs);
    println!("mean gap              {:.3} s", summary.mean_gap_secs);
    println!("max gap               {:.3} s", summary.max_gap_secs);
    println!("bpm sent as u16       {}", summary.bpm_u16_packets);
    println!(
        "contact supported     {}",
        summary.contact_supported_packets
    );
    println!("contact detected      {}", summary.contact_detected_packets);
    println!("energy field present  {}", summary.energy_packets);
    println!("R-R flag set          {}", summary.rr_flag_packets);
    println!("R-R intervals total   {}", summary.rr_total);
    if let Some((low, high)) = summary.bpm_range {
        println!("bpm range             {low} to {high}");
    }
    if let Some((low, high)) = summary.rr_range_ms {
        println!("R-R range             {low:.1} to {high:.1} ms");
    }
    println!("packets by flags byte");
    for (flags, count) in &summary.packets_by_flags {
        println!("  0x{flags:02x}  {count}");
    }
    println!("packets by length");
    for (len, count) in &summary.packets_by_len {
        println!("  {len} bytes  {count}");
    }
    println!("packets by R-R count");
    for (rr_count, count) in &summary.packets_by_rr_count {
        println!("  {rr_count}  {count}");
    }
    ExitCode::SUCCESS
}
