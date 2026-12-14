extends MenuController
# JOIN GAME: direct IP connection with progress and readable errors.

var _ip_edit: LineEdit
var _port_edit: LineEdit
var _status: Label
var _error: Label
var _connect_button: Button

func build() -> void:
	var v := make_panel(520, 10)
	add_title(v, "JOIN GAME", 36)
	_ip_edit = UIKit.line_edit("Server address (e.g. 192.168.1.20)", "127.0.0.1", 320)
	v.add_child(UIKit.row("Address", _ip_edit))
	_port_edit = UIKit.line_edit("Port", str(Constants.DEFAULT_PORT), 160)
	v.add_child(UIKit.row("Port", _port_edit))
	_status = UIKit.label("Not connected", 16, UIKit.MUTED)
	v.add_child(_status)
	_error = UIKit.label("", 15, UIKit.DANGER)
	v.add_child(_error)
	v.add_child(UIKit.spacer(6))
	_connect_button = add_button(v, "CONNECT", self, "_on_connect", true)
	add_button(v, "CANCEL", self, "_on_cancel")
	add_button(v, "BACK", self, "_on_back")

func _ready() -> void:
	._ready()
	NetworkManager.connect("connection_failed", self, "_on_failed")

func _exit_tree() -> void:
	if NetworkManager.is_connected("connection_failed", self, "_on_failed"):
		NetworkManager.disconnect("connection_failed", self, "_on_failed")

func _on_connect() -> void:
	_error.text = ""
	var port := int(_port_edit.text)
	if port <= 0 or port > 65535:
		_error.text = "That port is not valid."
		return
	_status.text = "Connecting to %s:%d ..." % [_ip_edit.text, port]
	if NetworkManager.join_game(_ip_edit.text, port):
		_connect_button.disabled = true
	else:
		_status.text = "Not connected"
		_error.text = NetworkManager.last_error

func _on_failed(message: String) -> void:
	_connect_button.disabled = false
	_status.text = "Not connected"
	_error.text = message

func _on_cancel() -> void:
	NetworkManager.disconnect_all()
	_connect_button.disabled = false
	_status.text = "Not connected"

func _on_back() -> void:
	NetworkManager.disconnect_all()
	go("main")
