use std::{collections::{HashMap, HashSet}, sync::Arc};
use axum::extract::ws::Message;
// use sqlx::PgPool;
use tokio::{sync::{RwLock, mpsc}, time::Instant};
use tower_http::cors::CorsLayer;
use uuid::Uuid;
use crate::config::Config;

type Users = Arc<RwLock<HashMap<Uuid, mpsc::Sender<Message>>>>;
type RoomsTest = Arc<RwLock<HashMap<String, HashMap<String, mpsc::Sender<Message>>>>>;
type Rooms = Arc<RwLock<HashMap<String, GameRoom>>>;

#[derive(PartialEq, Clone)]
pub enum GameStatus {
    Waiting, // Sedang di lobi, menunggu creator memulai
    Playing, // Game sedang berjalan
}

pub struct GameRoom {
    pub creator: String,                 // User ID pembuat room
    pub status: GameStatus,              // Status game saat ini
    pub connections: HashMap<String, mpsc::Sender<Message>>,
    pub registered_users: HashSet<String>, // Menyimpan user yang sudah join (untuk reconnect)
    pub player_order: Vec<String>,
    pub current_turn: usize,
    
    // Konfigurasi waktu
    pub game_time: u64,
    pub turn_time: u64,
    pub turn_timer: Instant,
    pub game_timer: Instant,
    
    // Status Jeda
    pub is_transitioning: bool,
    pub transition_timer: Instant,
}

#[derive(Clone)]
pub struct AppConfig {
    pub secret: String,
    pub cors: CorsLayer,
    pub access_ttl: u32,
    pub refresh_ttl: u32,
}


#[derive(Clone)]
pub struct AppState {
    pub app_config: Arc<AppConfig>,
    // pub database: PgPool,
    pub users: Users,
    pub rooms: Rooms,
    pub rooms_test: RoomsTest,
}

impl AppState {
    pub async fn new(config: Config) -> Self {
        let app_config = Arc::new(AppConfig {
            secret: config.jwt_secret,
            cors: config.cors,
            access_ttl: config.access_ttl,
            refresh_ttl: config.refresh_ttl,
        });

    
        Self {
            app_config,
            // database: pool,
            users: Arc::new(RwLock::new(HashMap::new())),
            rooms: Arc::new(RwLock::new(HashMap::new())),
            rooms_test: Arc::new(RwLock::new(HashMap::new())),
        }
    }
}