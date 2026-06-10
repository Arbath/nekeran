use axum::{extract::{Path, Query, State, WebSocketUpgrade, ws::{Message, WebSocket}}, response::IntoResponse};
use futures_util::{SinkExt, StreamExt};
use http::{StatusCode};
use tokio::sync::mpsc;
use serde::Deserialize;
use crate::{service::game::game_room_service, state::{AppState, GameStatus}};

#[derive(Deserialize)]
pub struct WsQuery {
    pub user_id: String,
    pub game_time: Option<u64>,
    pub turn_time: Option<u64>
}

pub async fn ws_game_room(
    Path(room_id): Path<String>,
    Query(query): Query<WsQuery>,
    State(state): State<AppState>,
    ws: WebSocketUpgrade
) -> Result<impl IntoResponse, StatusCode>{
    let user_id = query.user_id;

    // Validasi: Cek apakah user_id sudah ada di dalam room
    {
        let rooms = state.rooms.read().await;
        if let Some(room) = rooms.get(&room_id) {
            // Tolak jika koneksi dengan user_id ini sudah aktif
            if room.connections.contains_key(&user_id) {
                return Err(StatusCode::CONFLICT); 
            }
            
            // Tolak user BARU jika game sudah dimulai
            if room.status == GameStatus::Playing && !room.registered_users.contains(&user_id) {
                return Err(StatusCode::FORBIDDEN); 
            }
        }
    }

    Ok(ws.on_upgrade(move |socket| game_room_service(state, socket, room_id, user_id)))
}

pub async fn ws_room(
    Path(room_id): Path<String>,
    Query(query): Query<WsQuery>,
    State(state): State<AppState>,
    ws: WebSocketUpgrade
) -> Result<impl IntoResponse, StatusCode>{
    let user_id = query.user_id;

    // Validasi: Cek apakah user_id sudah ada di dalam room
    {
        let rooms = state.rooms_test.read().await;
        if let Some(room) = rooms.get(&room_id) {
            if room.contains_key(&user_id) {
                return Err(StatusCode::CONFLICT); 
            }
        }
    }

    Ok(ws.on_upgrade(move |socket| room_service(socket, room_id, user_id, state)))
}

pub async fn room_service(socket: WebSocket, room_id: String, user_id: String, state: AppState) {
    // Buat channel komunikasi untuk user ini
    let (tx, mut rx) = mpsc::channel::<Message>(100);

    // Masukkan user ke dalam state `rooms`
    {
        let mut rooms = state.rooms_test.write().await;
        let room = rooms.entry(room_id.clone()).or_insert_with(std::collections::HashMap::new);
        room.insert(user_id.clone(), tx);
    }

    // Pisahkan koneksi WebSocket menjadi pengirim (sender) dan penerima (receiver)
    let (mut sender, mut receiver) = socket.split();

    // Task untuk MENGIRIM pesan
    let mut send_task = tokio::spawn(async move {
        while let Some(msg) = rx.recv().await {
            if sender.send(msg).await.is_err() {
                break;
            }
        }
    });

    // Task untuk MENERIMA pesan dari klien dan MEM-BROADCAST
    let state_clone = state.clone();
    
    // Clone ID untuk dipindahkan (move) ke dalam async closure recv_task
    let room_id_recv = room_id.clone();
    let user_id_recv = user_id.clone();
    
    let mut recv_task = tokio::spawn(async move {
        while let Some(Ok(msg)) = receiver.next().await {
            if let Message::Text(text) = msg {
                // let formatted_string = format!("User {}: {}", &user_id_recv, text);
                // let broadcast_msg = Message::Text(Utf8Bytes::from(formatted_string));
                let broadcast_msg = Message::Text(text);
                
                let rooms = state_clone.rooms_test.read().await;
                if let Some(room) = rooms.get(&room_id_recv) {
                    for (uid, user_tx) in room.iter() {
                        if uid != &user_id_recv {
                            let _ = user_tx.send(broadcast_msg.clone()).await;
                        }
                    }
                }
            }
        }
    });

    // Tunggu sampai salah satu task terputus
    tokio::select! {
        _ = (&mut send_task) => recv_task.abort(),
        _ = (&mut recv_task) => send_task.abort(),
    };

    // Cleanup: Hapus user dari state saat koneksi terputus
    {
        let mut rooms = state.rooms_test.write().await;
        if let Some(room) = rooms.get_mut(&room_id) {
            room.remove(&user_id);
            if room.is_empty() {
                rooms.remove(&room_id);
            }
        }
    }
}