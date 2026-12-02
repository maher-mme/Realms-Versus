extends SceneTree
## 🧪 L'extension WebRTC est-elle chargée ? (classe native présente, offre créée)
func _initialize() -> void:
	var c := WebRTCPeerConnection.new()
	print("classe : ", c.get_class(), " | WebRTCLibPeerConnection existe : ", ClassDB.class_exists("WebRTCLibPeerConnection"))
	print("initialize : ", c.initialize({"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]}))
	var mp := WebRTCMultiplayerPeer.new()
	print("create_server : ", mp.create_server(), " | add_peer : ", mp.add_peer(c, 2), " | create_offer : ", c.create_offer())
	quit()
