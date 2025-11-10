# backend/utils/py_parser.py
# Parse Python files using Tree-sitter
from tree_sitter import Language, Parser
import tree_sitter_python as tspython
import json
import sys

# Load Python language
PY_LANGUAGE = Language(tspython.language())
parser = Parser()
parser.set_language(PY_LANGUAGE)

def extract_docstring(node):
    """Extract docstring from function/class node."""
    body = node.child_by_field_name("body")
    if not body or not body.children:
        return ""
    first = body.children[0]
    if first.type != "expression_statement":
        return ""
    expr = first.children[0] if first.children else None
    if expr and expr.type == "string":
        return expr.text.decode("utf8").strip().strip('\'"')
    return ""

def parse_python(source_code):
    """
    Parse Python source and extract:
    - imports
    - functions (name, params, docstring, calls)
    - classes (name, docstring, methods)
    """
    if not source_code.strip():
        return {"imports": [], "functions": [], "classes": []}

    tree = parser.parse(bytes(source_code, "utf8"))
    root = tree.root_node

    imports = []
    functions = []
    classes = []

    def traverse(node):
        if node.type == "import_statement":
            for child in node.children:
                if child.type == "dotted_name":
                    imports.append({"name": child.text.decode("utf8"), "alias": ""})
                elif child.type == "aliased_import":
                    name_node = child.child_by_field_name("name")
                    alias_node = child.child_by_field_name("alias")
                    name = name_node.text.decode("utf8") if name_node else ""
                    alias = alias_node.text.decode("utf8") if alias_node else ""
                    imports.append({"name": name, "alias": alias})

        elif node.type == "function_definition":
            name_node = node.child_by_field_name("name")
            params_node = node.child_by_field_name("parameters")
            if name_node:
                name = name_node.text.decode("utf8")
                params = [
                    p.text.decode("utf8")
                    for p in params_node.named_children
                    if p.type == "identifier"
                ] if params_node else []
                doc = extract_docstring(node)
                # Extract function calls (simple regex on body)
                body_text = node.child_by_field_name("body").text.decode("utf8") if node.child_by_field_name("body") else ""
                calls = [c.strip() for c in __import__("re").findall(r'\b([a-zA-Z_]\w*)\s*\(', body_text)]
                calls = [c for c in calls if c not in {"print", "len", "range", "list", "dict"}]
                functions.append({
                    "name": name,
                    "params": params,
                    "returns": "",
                    "docstring": doc,
                    "calls": list(set(calls))
                })

        elif node.type == "class_definition":
            name_node = node.child_by_field_name("name")
            if name_node:
                class_name = name_node.text.decode("utf8")
                doc = extract_docstring(node)
                methods = []
                body = node.child_by_field_name("body")
                if body:
                    for child in body.named_children:
                        if child.type == "function_definition":
                            mname = child.child_by_field_name("name").text.decode("utf8") if child.child_by_field_name("name") else ""
                            methods.append({
                                "name": mname,
                                "params": [],
                                "docstring": extract_docstring(child)
                            })
                classes.append({
                    "name": class_name,
                    "docstring": doc,
                    "methods": methods
                })

        for child in node.children:
            traverse(child)

    traverse(root)
    return {"imports": imports, "functions": functions, "classes": classes}

# For py_exec() in Jac
if __name__ == "__main__":
    input_data = json.loads(sys.argv[1]) if len(sys.argv) > 1 else {}
    content = input_data.get("content", "")
    result = parse_python(content)
    print(json.dumps(result))