use axum::{Router,routing::{get}};

use crate::state::AppState;

async fn home() -> &'static str {
    "Nekeran rust backend is running..."
}

pub fn routes() -> Router<AppState> {
    Router::new()
        .route("/", get(home))
}