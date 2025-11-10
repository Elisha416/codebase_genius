# backend/agents/code_analyzer.jac
import:py from utils.py_parser, *;
import graph.ccg;
import:py os;

walker code_analyzer {
    has repo_node: node;

    can analyze with `repo entry {
        # Plan priority files
        priority = llm.prompt("""
        From this file tree and README, list top 5 entry-point files (main.py, app.py, etc.).
        Return JSON: {"priority_files": [...]}
        """, {
            "tree": repo_node.file_tree,
            "readme": repo_node.readme_summary
        });

        for file_path in priority["priority_files"]:
            full_path = repo_node.temp_dir + "/" + file_path;
            if not os.path.exists(full_path): continue;

            content = open(full_path, "r").read();
            ast_data = parse_python(content);

            mod_node = spawn node::module(name=os.path.basename(file_path), path=file_path);
            repo_node ++> mod_node;

            # Imports
            for imp in ast_data["imports"]:
                imp_node = spawn node::module(name=imp["name"]);
                mod_node +>:imports(alias=imp.get("alias")):+> imp_node;

            # Classes
            for cls in ast_data["classes"]:
                class_node = spawn node::class(name=cls["name"], docstring=cls["docstring"]);
                mod_node ++> class_node;
                for method in cls["methods"]:
                    func_node = spawn node::function(
                        name=method["name"],
                        params=method["params"],
                        docstring=method["docstring"]
                    );
                    class_node ++> func_node;
                    func_node ++> class_node;  # belongs_to

            # Functions
            for func in ast_data["functions"]:
                func_node = spawn node::function(
                    name=func["name"],
                    params=func["params"],
                    returns=func["returns"],
                    docstring=func["docstring"]
                );
                mod_node ++> func_node;

                for call in func["calls"]:
                    callee = find node::function(name=call) or spawn node::function(name=call);
                    func_node ++> callee;

            mod_node.analyzed = true;

        repo_node.ccg_complete = true;
        report {"status": "success", "files_analyzed": len(priority["priority_files"])};
    }
}