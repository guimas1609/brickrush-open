param([string]$Godot = "godot", [switch]$TestArea)
$projectRoot = Split-Path -Parent $PSScriptRoot
if ($TestArea) {
    & $Godot --path $projectRoot res://scenes/test_area.tscn
} else {
    & $Godot --path $projectRoot
}
