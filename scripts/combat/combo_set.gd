class_name ComboSet
extends Resource
## Named combo pattern consisting of one or more ComboStep entries under a moveset category.

@export var category: StringName = &"combo"
@export var weight: float = 1.0
@export var steps: Array[ComboStep] = []
