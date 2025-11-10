# backend/main.jac
# Codebase Genius — Public HTTP API

import:py from agents.supervisor, *;
import:py from agents.repo_mapper, *;
import:py from agents.code_analyzer, *;
import:py from agents.doc_genie, *;
import:py os;
import:py json;

glob llm_provider: str = "gemini";

walker generate_docs {
    has github_url: str;

    can process with `root entry {
        if (!github_url or !github_url.startswith("https://github.com/")) {
            report {"success": false, "error": "Invalid GitHub URL"};
            disengage;
        }

        supervisor = spawn code_genius_supervisor(github_url=github_url);
        result = spawn supervisor();

        report result;
    }
}

walker health {
    can check with `root entry {
        report {
            "status": "Codebase Genius API is running",
            "version": "1.0",
            "llm": llm_provider,
            "timestamp": std.time.now()
        };
    }
}