class_name BookPanel
extends PanelContainer
## A list of books, and the page of the chosen one.

var _chosen: BookData

@onready var _list: VBoxContainer = %BookList


func open() -> void:
	if _chosen == null and not GameData.books.is_empty():
		_chosen = GameData.books[0]
	show()
	_refresh()


func _refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for book in GameData.books:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.text = book.title
		button.disabled = book == _chosen
		button.pressed.connect(func() -> void:
			_chosen = book
			_refresh())
		_list.add_child(button)
	if _chosen:
		%BookTitle.text = _chosen.title
		%BookText.text = _chosen.text
