use std::{collections::HashMap};
use axum::extract::ws::{Message, Utf8Bytes, WebSocket};
use futures_util::{SinkExt, StreamExt};
use tokio::sync::mpsc;

use crate::state::{AppState, GameRoom, GameStatus};

pub async fn game_room_service(state: AppState, socket: WebSocket, room_id: String, user_id: String) {
    let (tx, mut rx) = mpsc::channel::<Message>(100);

    // 1. SETUP GAME ROOM ATAU RECONNECT
    let mut is_new_room = false;
    {
        let mut rooms = state.rooms.write().await;
        if !rooms.contains_key(&room_id) {
            is_new_room = true;
            let mut registered_users = std::collections::HashSet::new();
            registered_users.insert(user_id.clone());

            rooms.insert(room_id.clone(), GameRoom {
                creator: user_id.clone(), // Orang pertama otomatis jadi creator
                status: GameStatus::Waiting,
                connections: HashMap::new(),
                registered_users,
                player_order: Vec::new(),
                current_turn: 0,
                game_time: 600, // Default 10 Menit
                turn_time: 10,  // Default 10 Detik
                turn_timer: tokio::time::Instant::now(),
                game_timer: tokio::time::Instant::now(),
                is_transitioning: false,
                transition_timer: tokio::time::Instant::now(),
            });
        }
        
        let room = rooms.get_mut(&room_id).unwrap();
        room.connections.insert(user_id.clone(), tx);
        
        // Daftarkan ke urutan main jika belum ada (berguna untuk fase Waiting & Reconnect)
        if !room.player_order.contains(&user_id) {
            room.player_order.push(user_id.clone());
        }
        room.registered_users.insert(user_id.clone());
    }

    // 2. BACKGROUND TICKER
    if is_new_room {
        let state_ticker = state.clone();
        let room_id_ticker = room_id.clone();
        
        tokio::spawn(async move {
            let mut interval = tokio::time::interval(std::time::Duration::from_secs(1));
            loop {
                interval.tick().await;
                let mut rooms = state_ticker.rooms.write().await;
                
                if let Some(room) = rooms.get_mut(&room_id_ticker) {
                    // Hentikan ticker dan hapus room jika tidak ada orang sama sekali
                    if room.connections.is_empty() { break; }

                    // Jika masih di fase Waiting, tahan timer (tidak lakukan apa-apa)
                    if room.status == GameStatus::Waiting { continue; }

                    // --- LOGIKA PLAYING ---
                    if room.game_timer.elapsed().as_secs() >= room.game_time {
                        let msg = Message::Text(Utf8Bytes::from("SYS|GAME_OVER|Waktu game habis"));
                        for tx in room.connections.values() { let _ = tx.send(msg.clone()).await; }
                        break; 
                    }

                    if room.is_transitioning {
                        let elapsed_trans = room.transition_timer.elapsed().as_secs();
                        if elapsed_trans >= 3 {
                            room.is_transitioning = false;
                            room.turn_timer = tokio::time::Instant::now();
                            let msg = Message::Text(Utf8Bytes::from(format!("SYS|TURN_START|{}", room.player_order[room.current_turn])));
                            for tx in room.connections.values() { let _ = tx.send(msg.clone()).await; }
                        } else {
                            let msg = Message::Text(Utf8Bytes::from(format!("SYS|TRANSITION_TICK|{}", 3 - elapsed_trans)));
                            for tx in room.connections.values() { let _ = tx.send(msg.clone()).await; }
                        }
                        continue;
                    }

                    let elapsed_turn = room.turn_timer.elapsed().as_secs();
                    if elapsed_turn >= room.turn_time {
                        room.current_turn = (room.current_turn + 1) % room.player_order.len();
                        room.is_transitioning = true;
                        room.transition_timer = tokio::time::Instant::now();

                        let msg = Message::Text(Utf8Bytes::from(format!("SYS|TIMEOUT|{}", room.player_order[room.current_turn])));
                        for tx in room.connections.values() { let _ = tx.send(msg.clone()).await; }
                    } else {
                        let remaining_time = room.turn_time - elapsed_turn;
                        let msg = Message::Text(Utf8Bytes::from(format!("SYS|TICK|{}", remaining_time)));
                        for tx in room.connections.values() { let _ = tx.send(msg.clone()).await; }
                    }
                } else {
                    break;
                }
            }
        });
    }

    let (mut sender, mut receiver) = socket.split();

    let mut send_task = tokio::spawn(async move {
        while let Some(msg) = rx.recv().await { if sender.send(msg).await.is_err() { break; } }
    });

    // 3. TASK PENERIMA
    let state_clone = state.clone();
    let room_id_recv = room_id.clone();
    let user_id_recv = user_id.clone();
    
    let mut recv_task = tokio::spawn(async move {
        while let Some(Ok(msg)) = receiver.next().await {
            if let Message::Text(text) = msg {
                let mut rooms = state_clone.rooms.write().await;
                if let Some(room) = rooms.get_mut(&room_id_recv) {
                    
                    // FASE WAITING: Intercept perintah dari Creator
                    if room.status == GameStatus::Waiting {
                        // Hanya creator yang bisa mengatur game
                        if user_id_recv == room.creator {
                            if text.starts_with("CMD|SET|") {
                                // Format: CMD|SET|<game_time>|<turn_time> (contoh: CMD|SET|1200|15)
                                let parts: Vec<&str> = text.split('|').collect();
                                if parts.len() == 4 {
                                    if let (Ok(gt), Ok(tt)) = (parts[2].parse::<u64>(), parts[3].parse::<u64>()) {
                                        room.game_time = gt;
                                        room.turn_time = tt;
                                        let update_msg = Message::Text(Utf8Bytes::from(format!("SYS|CONFIG_UPDATED|{}|{}", gt, tt)));
                                        for tx in room.connections.values() { let _ = tx.send(update_msg.clone()).await; }
                                    }
                                }
                            } else if text == "CMD|START" {
                                room.status = GameStatus::Playing;
                                room.game_timer = tokio::time::Instant::now();
                                room.is_transitioning = true; // Mulai dengan jeda 3 detik
                                room.transition_timer = tokio::time::Instant::now();
                                
                                let start_msg = Message::Text(Utf8Bytes::from("SYS|GAME_STARTED"));
                                for tx in room.connections.values() { let _ = tx.send(start_msg.clone()).await; }
                            }
                        }
                        continue; // Jangan proses pesan chat biasa saat status Waiting
                    }

                    // FASE PLAYING: Logika Turn-Based
                    if room.is_transitioning { continue; }
                    
                    let current_player = &room.player_order[room.current_turn];
                    if current_player != &user_id_recv { continue; }
                    if room.turn_timer.elapsed().as_secs() > room.turn_time { continue; }

                    let broadcast_msg = Message::Text(text);
                    for (uid, user_tx) in room.connections.iter() {
                        if uid != &user_id_recv { let _ = user_tx.send(broadcast_msg.clone()).await; }
                    }

                    room.current_turn = (room.current_turn + 1) % room.player_order.len();
                    room.is_transitioning = true;
                    room.transition_timer = tokio::time::Instant::now();

                    let next_player = &room.player_order[room.current_turn];
                    let notice = Message::Text(Utf8Bytes::from(format!("SYS|NEXT_TURN_IN_3|{}", next_player)));
                    for user_tx in room.connections.values() { let _ = user_tx.send(notice.clone()).await; }
                }
            }
        }
    });

    tokio::select! {
        _ = (&mut send_task) => recv_task.abort(),
        _ = (&mut recv_task) => send_task.abort(),
    };

    // 4. CLEANUP SAAT DISCONNECT
    {
        let mut rooms = state.rooms.write().await;
        if let Some(room) = rooms.get_mut(&room_id) {
            // Selalu hapus koneksi aktif agar tidak error saat kirim pesan
            room.connections.remove(&user_id);
            
            // Jika sedang WAITING, user yang keluar dihapus sepenuhnya dari game
            if room.status == GameStatus::Waiting {
                room.registered_users.remove(&user_id);
                if let Some(pos) = room.player_order.iter().position(|x| x == &user_id) {
                    room.player_order.remove(pos);
                }
            }
            // CATATAN: Jika game PLAYING, kita biarkan di `player_order` agar
            // mereka tetap memiliki giliran (otomatis di-skip oleh timer)
            // dan bisa reconnect kembali.

            // Hapus room jika tidak ada koneksi sama sekali (semua pemain leave/disconnect)
            if room.connections.is_empty() {
                rooms.remove(&room_id);
            }
        }
    }
}