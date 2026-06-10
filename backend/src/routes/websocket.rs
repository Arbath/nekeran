use axum::{Router, routing::get};
use crate::{handler::websocket::*, state::AppState};

pub fn routes() -> Router<AppState> {
    Router::new()
        .route("/room/{room_id}", get(ws_game_room))
        .route("/room/test/{room_id}", get(ws_room))
}