class_name BookData
extends Resource
## A book to read at a bookshelf.

@export var title: String
@export_multiline var text: String
## Lower numbers come first on the shelf.
@export var order := 0
