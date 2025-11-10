# backend/agents/supervisor.jac
import:py from repo_mapper, *;
import:py from code_analyzer, *;
import:py from doc_genie, *;
import graph.ccg;

walker code_genius_supervisor {
    has github_url: str;

    can orchestrate with `root entry {
        print("🚀 Codebase Genius - Starting Documentation Generation");
        print("=" * 60);
        print(f"Repository: {github_url}");
        print("=" * 60);

        # Step 1: Map repo
        mapper = spawn repo_mapper(repo_url=github_url);
        map_result = spawn mapper();
        if (!map_result or map_result.get("status") != "success") {
            report {"success": false, "error": "Failed to map repository"};
            disengage;
        }

        repo_node = here ++> node::repo(name=map_result["repo_name"], temp_dir=map_result["temp_dir"]);

        # Step 2: Analyze code
        analyzer = spawn code_analyzer(repo_node=repo_node);
        analysis_result = spawn analyzer();
        if (!analysis_result or analysis_result.get("status") != "success") {
            report {"success": false, "error": "Failed to analyze code"};
            disengage;
        }

        # Step 3: Generate docs
        genie = spawn doc_genie(repo_node=repo_node);
        doc_result = spawn genie();
        if (!doc_result or doc_result.get("status") != "success") {
            report {"success": false, "error": "Failed to generate documentation"};
            disengage;
        }

        print("\n✅ Documentation Complete!");
        report {
            "success": true,
            "repo": map_result["repo_name"],
            "output_path": doc_result["output_path"],
            "download_url": "/outputs/" + map_result["repo_name"] + "/docs.md"
        };
    }
}