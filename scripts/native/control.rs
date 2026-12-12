// The same thin native adapter is used for all three host languages.
unsafe extern "C" {
    fn run_control(factory: Option<extern "C" fn() -> *mut std::ffi::c_void>) -> i32;
}
fn main() {
    // No callbacks. The linked implementation owns the entire event loop.
    std::process::exit(unsafe { run_control(None) });
}
