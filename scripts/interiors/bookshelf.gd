class_name Bookshelf
extends Furniture
## Opens the books in data/books/.


func interact(_player: Player) -> void:
	EventBus.books_opened.emit(self)
