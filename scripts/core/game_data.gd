extends Node
## Finds item, building, crop, recipe and book definitions. New .tres files in data/ are picked up automatically.

const ITEMS_DIR := "res://data/items"
const BUILDINGS_DIR := "res://data/buildings"
const CROPS_DIR := "res://data/crops"
const RECIPES_DIR := "res://data/recipes"
const BOOKS_DIR := "res://data/books"

var items: Dictionary[StringName, ItemData] = {}
var buildings: Dictionary[StringName, BuildingData] = {}
var crops: Dictionary[StringName, CropData] = {}
var recipes: Dictionary[StringName, RecipeData] = {}
## In shelf order.
var books: Array[BookData] = []


func _ready() -> void:
	for resource in _load_dir(ITEMS_DIR):
		if resource is ItemData:
			items[resource.id] = resource
	for resource in _load_dir(BUILDINGS_DIR):
		if resource is BuildingData:
			buildings[resource.id] = resource
	for resource in _load_dir(CROPS_DIR):
		if resource is CropData:
			crops[resource.id] = resource
	for resource in _load_dir(RECIPES_DIR):
		if resource is RecipeData:
			recipes[resource.id] = resource
	for resource in _load_dir(BOOKS_DIR):
		if resource is BookData:
			books.append(resource)
	books.sort_custom(func(a: BookData, b: BookData) -> bool: return a.order < b.order)


func _load_dir(path: String) -> Array[Resource]:
	var found: Array[Resource] = []
	for file in ResourceLoader.list_directory(path):
		if file.ends_with(".tres"):
			found.append(load(path.path_join(file)))
	return found
