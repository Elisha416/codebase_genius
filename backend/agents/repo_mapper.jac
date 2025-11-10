# backend/agents/repo_mapper.jac
import:py from utils.py_clone, *;
import:py from utils.py_tree, *;
import:py os;

node repo {
    has url: str;
    has name: str;
    has temp_dir: str;
    has file_tree: dict;
    has readme_summary: str;
}

edge contains;

walker repo_mapper {
    has repo_url: str;

    can map with `root entry {
        clone_result = py_exec("utils.py_clone", {"url": repo_url});
        if "error" in clone_result {
            report {"status": "error", "error": clone_result["error"]};
            disengage;
        }

        repo_node = spawn node::repo(
            url=repo_url,
            name=clone_result["name"],
            temp_dir=clone_result["path"]
        );
        here ++> repo_node;

        # Build file tree
        tree_result = py_exec("utils.py_tree", {"root": clone_result["path"]});
        repo_node.file_tree = tree_result;

        # Summarize README
        readme_path = clone_result["path"] + "/README.md";
        if os.path.exists(readme_path):
            content = open(readme_path, "r").read();
            summary = llm.prompt("Summarize this README in 3 sentences:", content);
            repo_node.readme_summary = summary;
        else:
            repo_node.readme_summary = "No README found.";

        report {
            "status": "success",
            "repo_name": clone_result["name"],
            "temp_dir": clone_result["path"],
            "file_tree": tree_result,
            "readme_summary": repo_node.readme_summary
        };
    }
}