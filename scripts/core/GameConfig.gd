extends Node

# Kích thước bản đồ (mét)
const MAP_SIZE: float = 512.0
const MAP_HALF: float = MAP_SIZE * 0.5
const MAP_RESOLUTION: int = 160 # Lưới địa hình chi tiết

# Mực nước sông
const WATER_LEVEL: float = -1.2

# Vùng an toàn cho Camera (không bao giờ thấy mép trống bản đồ)
const CAMERA_MARGIN: float = 68.0
const CAMERA_MIN_ZOOM: float = 18.0
const CAMERA_MAX_ZOOM: float = 95.0
const CAMERA_PITCH_MIN: float = -68.0
const CAMERA_PITCH_MAX: float = -35.0
