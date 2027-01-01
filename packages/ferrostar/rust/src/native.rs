//! The C API that `lib/src/bindings_native.dart` binds.
//!
//! Functions that can fail take an `error` out parameter. On failure they
//! return null and point it at a message. Every string that is returned is
//! freed with [`ferrostar_string_free`].

use crate::{ABI_VERSION, session};
use session::Session;
use std::{
    ffi::{CStr, CString, c_char},
    panic::{AssertUnwindSafe, catch_unwind},
    ptr::null_mut,
};

type ErrorOut = *mut *mut c_char;

#[unsafe(no_mangle)]
pub extern "C" fn ferrostar_abi_version() -> u32 {
    ABI_VERSION
}

/// # Safety
/// `response` is a C string, `error` is writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn ferrostar_parse_osrm(
    response: *const c_char,
    polyline_precision: u32,
    error: ErrorOut,
) -> *mut c_char {
    run(error, || {
        session::parse_osrm(unsafe { text(response) }?, polyline_precision)
    })
    .map_or(null_mut(), to_c)
}

/// # Safety
/// `route` and `config` are C strings, `error` is writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn ferrostar_session_new(
    route: *const c_char,
    config: *const c_char,
    error: ErrorOut,
) -> *mut Session {
    run(error, || {
        Session::new(unsafe { text(route) }?, unsafe { text(config) }?)
    })
    .map_or(null_mut(), |session| Box::into_raw(Box::new(session)))
}

/// # Safety
/// `session` is a live session, `location` a C string, `error` is writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn ferrostar_session_start(
    session: *mut Session,
    location: *const c_char,
    error: ErrorOut,
) -> *mut c_char {
    run(error, || {
        unsafe { &mut *session }.start(unsafe { text(location) }?)
    })
    .map_or(null_mut(), to_c)
}

/// # Safety
/// `session` is a live session, `location` a C string, `error` is writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn ferrostar_session_update(
    session: *mut Session,
    location: *const c_char,
    error: ErrorOut,
) -> *mut c_char {
    run(error, || {
        unsafe { &mut *session }.update(unsafe { text(location) }?)
    })
    .map_or(null_mut(), to_c)
}

/// # Safety
/// `session` is a live session, `error` is writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn ferrostar_session_advance(
    session: *mut Session,
    error: ErrorOut,
) -> *mut c_char {
    run(error, || unsafe { &mut *session }.advance()).map_or(null_mut(), to_c)
}

/// # Safety
/// `session` is null or a live session, which must not be used afterwards.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn ferrostar_session_free(session: *mut Session) {
    if !session.is_null() {
        drop(unsafe { Box::from_raw(session) });
    }
}

/// # Safety
/// `string` is null or a string that this library returned.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn ferrostar_string_free(string: *mut c_char) {
    if !string.is_null() {
        drop(unsafe { CString::from_raw(string) });
    }
}

unsafe fn text<'a>(string: *const c_char) -> Result<&'a str, String> {
    unsafe { CStr::from_ptr(string) }
        .to_str()
        .map_err(|e| e.to_string())
}

/// JSON escapes NUL, and no message of ours has one, so this never cuts.
fn to_c(string: String) -> *mut c_char {
    CString::new(string.replace('\0', "")).map_or(null_mut(), CString::into_raw)
}

/// Runs `f`. Turns a failure or a panic, which must not cross into Dart, into
/// a message in `error`.
fn run<T>(error: ErrorOut, f: impl FnOnce() -> Result<T, String>) -> Option<T> {
    let message = match catch_unwind(AssertUnwindSafe(f)) {
        Ok(Ok(value)) => return Some(value),
        Ok(Err(message)) => message,
        Err(panic) => match (panic.downcast_ref::<&str>(), panic.downcast_ref::<String>()) {
            (Some(message), _) => format!("internal error: {message}"),
            (_, Some(message)) => format!("internal error: {message}"),
            _ => "internal error".into(),
        },
    };
    unsafe { *error = to_c(message) };
    None
}
