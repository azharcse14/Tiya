pub use tinyasr;

/// Monotonic seconds, for `tinyasr_session_new`: with a clock it measures its
/// own speed and does less optional work on a slow phone.
#[unsafe(no_mangle)]
pub extern "C" fn tiya_clock() -> f64 {
    static START: std::sync::OnceLock<std::time::Instant> = std::sync::OnceLock::new();
    START.get_or_init(std::time::Instant::now).elapsed().as_secs_f64()
}
