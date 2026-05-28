# NEKERAN (Multiplayer Real-time Game)

Real-time Multiplayer Physics-based Marble Game

## Catatan Portofolio

Repositori ini berbentuk monorepo yang berisi source code game Godot 4 (Frontend) di root direktori dan service Rust (Backend) di dalam folder `backend/`.

Walaupun mencakup keseluruhan proyek, dokumentasi ini secara khusus menyoroti arsitektur Backend (Rust + Axum) sebagai portofolio teknis.

---

# Struktur Proyek

Repositori ini menggabungkan Frontend dan Backend untuk memudahkan pengembangan:

```text
nekeran/
├── backend/              # Source code Rust (Axum, Tokio, SQLx) untuk server
├── export/               # Hasil build/ekspor HTML5 (WebAssembly) dari Godot
├── kelereng*.tscn/gd     # Scene dan Script pemain/kelereng (Frontend Godot)
├── world.tscn/gd         # Scene arena permainan utama (Frontend Godot)
├── project.godot         # File konfigurasi utama project Godot 4
└── README.md             # Dokumentasi proyek
```

---

# Ringkasan Proyek

NEKERAN adalah adaptasi digital dari permainan kelereng tradisional Indonesia yang dibawa ke platform web. Game ini menampilkan gameplay fisik 2D (sentilan, pantulan, gesekan lantai) dengan sistem kompetitif (high-stakes), di mana pemain bertaruh menggunakan koleksi kelereng virtual mereka.

Tantangan teknis utama dari proyek ini adalah menangani sinkronisasi fisika real-time dengan latensi serendah mungkin dan membangun Authoritative Server untuk mencegah manipulasi data (cheating) oleh client.

---

# Sorotan Teknis Backend (Core Architecture)

Backend NEKERAN dibangun dengan Rust menggunakan framework Axum dan async runtime Tokio. Pilihan ini diambil untuk mencapai penggunaan memori yang sangat rendah (footprint kecil) dan performa konkurensi yang masif untuk menangani ribuan koneksi WebSocket.

## 1. Authoritative Server & Anti-Cheat

Dalam game dengan sistem taruhan (pemenang mengambil kelereng yang dipertaruhkan), keamanan adalah hal mutlak.

* Client (Godot) hanya bertugas sebagai terminal rendering dan pengirim input (drag-and-release vector).
* Rust Backend melakukan validasi seluruh input, memproses kalkulasi tabrakan 2D dasar, dan memastikan posisi akhir kelereng.
* Jika ada ketidaksesuaian antara posisi di client dan server, posisi dari server yang akan memaksa (override) state di client.

## 2. Real-time WebSocket Synchronization

Komunikasi full-duplex ditangani oleh Axum WebSockets.

Sistem room diimplementasikan menggunakan arsitektur Actor Model ringan dengan channels dari `tokio::sync::mpsc` dan `tokio::sync::broadcast` untuk state-broadcasting 60 tick-per-second (TPS).

## 3. Transaksi Database yang Aman (ACID)

Sistem Taruhan (The Ante) dan Marketplace kulit kelereng (skins) membutuhkan konsistensi data yang tinggi.

Menggunakan PostgreSQL dengan eksekusi transaksi yang ketat untuk mencegah race conditions saat dua pemain memasukkan kelereng ke dalam "Pot" taruhan di waktu yang bersamaan.

## 4. Global Leaderboard System

Menampilkan pemain dengan kemenangan terbanyak dan koleksi kelereng terbesar secara real-time.

Dioptimalkan dengan caching untuk mengurangi beban query langsung ke database utama.

---

# Tech Stack

* Language: Rust (Backend), GDScript (Frontend)
* Web Framework & WebSockets: Axum, Tower
* Async Runtime: Tokio
* Database & ORM: PostgreSQL, SQLx (Compile-time checked SQL queries)
* Client Engine: Godot 4 (WebAssembly Export)
* Infrastructure: Docker, Docker Compose, Nginx

---

# Contoh Payload WebSocket (Message Protocol)

Komunikasi antara Godot dan Rust dipaketkan menggunakan JSON (dapat diubah ke MessagePack di tahap production).

## Client -> Server (Action Input)

```json
{
  "event": "FLICK_ACTION",
  "data": {
    "marble_id": "mrb_123",
    "vector_x": 15.5,
    "vector_y": -42.1,
    "power": 85.0
  }
}
```

## Server -> Client (State Sync - Broadcast)

```json
{
  "event": "STATE_UPDATE",
  "timestamp": 1682124500,
  "data": {
    "active_player": "usr_789",
    "marbles": [
      {
        "id": "mrb_123",
        "x": 120.4,
        "y": 450.2,
        "vel_x": 0.0,
        "vel_y": 0.0
      },
      {
        "id": "mrb_456",
        "x": 300.1,
        "y": 460.5,
        "vel_x": 0.0,
        "vel_y": 0.0
      }
    ]
  }
}
```

---

# Cara Menjalankan (Getting Started)

## Prasyarat

* Rust & Cargo (v1.75+)
* Docker & Docker Compose (Untuk Database)
* Godot Engine 4.x (Opsional, jika ingin mengedit frontend)

---

# 1. Menjalankan Backend (Rust)

## Clone repositori dan masuk ke folder backend

```bash
git clone https://github.com/username/nekeran.git
cd nekeran/backend
```

## Jalankan Database via Docker

```bash
docker-compose up -d db
```

## Setup Environment Variables

Salin `.env.example` ke `.env` dan sesuaikan kredensial database.

```bash
cp .env.example .env
```

## Jalankan Migrasi Database (SQLx)

```bash
cargo install sqlx-cli
sqlx database setup
```

## Jalankan Server Backend

```bash
cargo run --release
```

Server akan berjalan di:

```text
ws://127.0.0.1:3000/ws
```

---

# 2. Menjalankan Frontend Game (Godot)

Ada dua cara untuk menjalankan game klien:

## Opsi A: Menjalankan hasil Web Export (Termudah)

Jika Anda hanya ingin mencoba gamenya langsung di browser:

1. Buka terminal baru, kembali ke root direktori `nekeran`.
2. Masuk ke folder export:

```bash
cd export
```

3. Jalankan local server (misal menggunakan Python):

```bash
python -m http.server 8000
```

4. Buka browser dan akses:

```text
http://localhost:8000
```

---

## Opsi B: Membuka melalui Godot Editor

1. Buka Godot Engine 4.
2. Pilih **Import** dan arahkan ke file `project.godot` yang ada di root direktori repositori ini.
3. Tekan `F5` atau tombol **Play** di dalam editor Godot untuk menjalankan game secara langsung.

---

# Roadmap Proyek & Status

Berdasarkan Game Design Document (GDD) versi 0.1:

* [x] Fase Prototipe: Setup TCP/WebSocket, implementasi echo server dasar.
* [x] Fase Alpha: Autentikasi pemain, integrasi PostgreSQL, CRUD saldo kelereng, sistem pembuatan Room dan matchmaking sederhana.
* [ ] Fase Beta (Current): Sinkronisasi Authoritative Physics, integrasi transaksi Taruhan (The Ante), Global Leaderboard.
* [ ] Production / Release: Sistem Marketplace untuk skins, optimasi payload ke MessagePack, containerized deployment ke layanan cloud.

---

By: **Arbath Abdurrahman**

