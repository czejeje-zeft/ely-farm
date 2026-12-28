extends "res://estate_geometry_a100_r51_candidate.gd"
const LazyAnimals=preload("res://animal_a21_lazy_visuals_a111_candidate.gd")
func create_animal_manager()->AnimalA21Manager:return LazyAnimals.new()
