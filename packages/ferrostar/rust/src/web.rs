//! The JavaScript API that `lib/src/bindings_web.dart` binds.

use crate::{ABI_VERSION, session};
use wasm_bindgen::prelude::*;

#[wasm_bindgen(js_name = abiVersion)]
pub fn abi_version() -> u32 {
    ABI_VERSION
}

#[wasm_bindgen(js_name = parseOsrm)]
pub fn parse_osrm(response: &str, polyline_precision: u32) -> Result<String, JsError> {
    js(session::parse_osrm(response, polyline_precision))
}

#[wasm_bindgen]
pub struct Session(session::Session);

#[wasm_bindgen]
impl Session {
    #[wasm_bindgen(constructor)]
    pub fn new(route: &str, config: &str) -> Result<Session, JsError> {
        js(session::Session::new(route, config)).map(Session)
    }

    pub fn start(&mut self, location: &str) -> Result<String, JsError> {
        js(self.0.start(location))
    }

    pub fn update(&mut self, location: &str) -> Result<String, JsError> {
        js(self.0.update(location))
    }

    pub fn advance(&mut self) -> Result<String, JsError> {
        js(self.0.advance())
    }
}

fn js<T>(result: Result<T, String>) -> Result<T, JsError> {
    result.map_err(|message| JsError::new(&message))
}
