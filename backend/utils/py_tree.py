# backend/utils/py_tree.py
# Build structured file tree, ignoring junk
import os
import json
import sys

# Directories to ignore
IGNORE_DIRS = {'.git', '__pycache__', 'node_modules', '.venv', 'venv', 'dist', 'build', '.jac'}

def build_tree(root_path):
    """
    Recursively build file tree as nested dict.
    Ignores irrelevant directories.
    """
    tree = {}
    try:
        for item in sorted(os.listdir(root_path)):
            if item in IGNORE_DIRS:
                continue
            item_path = os.path.join(root_path, item)
            if os.path.isdir(item_path):
                subtree = build_tree(item_path)
                if subtree:  # Only include non-empty dirs
                    tree[item] = subtree
            else:
                tree[item] = None  # File
    except (PermissionError, OSError):
        pass  # Skip unreadable
    return tree

# For py_exec() in Jac
if __name__ == "__main__":
    input_data = json.loads(sys.argv[1]) if len(sys.argv) > 1 else {}
    root = input_data.get("root", "")
    result = build_tree(root) if root and os.path.isdir(root) else {}
    print(json.dumps(result))