use ferrostar::{
    models::{Route, UserLocation},
    navigation_controller::{
        NavigationController, Navigator,
        models::{NavState, SerializableNavigationControllerConfig, TripState},
    },
    routing_adapters::{RouteResponseParser, osrm::OsrmResponseParser},
};
use serde::Serialize;

/// Parses an OSRM response into a JSON list of routes.
pub fn parse_osrm(response: &str, polyline_precision: u32) -> Result<String, String> {
    let routes = OsrmResponseParser::new(polyline_precision)
        .parse_response(response.as_bytes().to_vec())
        .map_err(|e| e.to_string())?;
    to_json(&routes)
}

/// The navigation along one route.
pub struct Session {
    controller: NavigationController,
    /// `None` until [`Session::start`], and after a panic.
    state: Option<NavState>,
}

/// What Dart gets after every change.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct Update {
    /// The number of steps left. Dart has the route, so the steps themselves
    /// stay out: a long route has megabytes of them.
    remaining_step_count: usize,
    trip: TripState,
}

impl Session {
    pub fn new(route: &str, config: &str) -> Result<Self, String> {
        let route: Route = from_json(route)?;
        let config: SerializableNavigationControllerConfig = from_json(config)?;
        Ok(Self {
            controller: NavigationController::new(route, config.into()),
            state: None,
        })
    }

    pub fn start(&mut self, location: &str) -> Result<String, String> {
        let location: UserLocation = from_json(location)?;
        self.set(self.controller.get_initial_state(location))
    }

    pub fn update(&mut self, location: &str) -> Result<String, String> {
        let location = from_json(location)?;
        let state = self.take()?;
        self.set(self.controller.update_user_location(location, state))
    }

    pub fn advance(&mut self) -> Result<String, String> {
        let state = self.take()?;
        self.set(self.controller.advance_to_next_step(state))
    }

    fn take(&mut self) -> Result<NavState, String> {
        self.state
            .take()
            .ok_or_else(|| "the session has not been started".into())
    }

    fn set(&mut self, state: NavState) -> Result<String, String> {
        let mut trip = state.trip_state();
        self.state = Some(state);
        let steps = match &mut trip {
            TripState::Navigating {
                remaining_steps, ..
            } => std::mem::take(remaining_steps),
            _ => vec![],
        };
        to_json(&Update {
            remaining_step_count: steps.len(),
            trip,
        })
    }
}

fn from_json<T: serde::de::DeserializeOwned>(json: &str) -> Result<T, String> {
    serde_json::from_str(json).map_err(|e| e.to_string())
}

fn to_json(value: &impl Serialize) -> Result<String, String> {
    serde_json::to_string(value).map_err(|e| e.to_string())
}
