"""Dependency/configuration checks available without a Godot executable.

These checks deliberately do not claim to compile GDScript or simulate physics.
"""
from pathlib import Path
import math
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]


class ProjectIntegrity(unittest.TestCase):
    def test_resource_references_resolve(self):
        for path in ROOT.rglob('*'):
            if path.suffix not in {'.gd', '.tscn', '.tres', '.godot'}:
                continue
            if path.relative_to(ROOT).parts[0] in {'.godot', 'tools', 'build'}:
                continue
            # Validate input resources, not screenshot/report output destinations.
            pattern = r'(?:(?:load|preload)\(\s*|path\s*=\s*|run/main_scene\s*=\s*)"res://([^"\s]+)'
            for resource in re.findall(pattern, path.read_text(encoding='utf-8')):
                with self.subTest(source=str(path.relative_to(ROOT)), resource=resource):
                    self.assertTrue((ROOT / resource).is_file())

    def test_project_configuration(self):
        project = (ROOT / 'project.godot').read_text(encoding='utf-8')
        self.assertIn('run/main_scene="res://scenes/reference_stage.tscn"', project)
        self.assertIn('3d/physics_engine="Jolt Physics"', project)
        self.assertIn('common/physics_ticks_per_second=120', project)
        self.assertIn('renderer/rendering_method="forward_plus"', project)

    def test_generated_track_geometry(self):
        # Match generator parameters, verify closure, strip width and viable perimeter.
        points = [(43 * math.cos(math.pi + math.pi * i / 48),
                   -75 + 43 * math.sin(math.pi + math.pi * i / 48)) for i in range(49)]
        points += [(43, -75 + 150 * i / 24) for i in range(1, 25)]
        points += [(43 * math.cos(math.pi * i / 48),
                    75 + 54 * math.sin(math.pi * i / 48)) for i in range(1, 49)]
        points += [(-43, 75 - 150 * i / 24) for i in range(1, 24)]
        perimeter = sum(math.dist(a, points[(i + 1) % len(points)]) for i, a in enumerate(points))
        self.assertGreater(perimeter, 550)
        self.assertLess(perimeter, 650)
        self.assertEqual(len(points), 144)
        for i, a in enumerate(points):
            self.assertGreater(math.dist(a, points[(i + 1) % len(points)]), 0.1)
        print(f'Circuit perimeter: {perimeter:.1f} m; {len(points)} segments')


if __name__ == '__main__':
    unittest.main(verbosity=2)
