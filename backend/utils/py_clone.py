# backend/utils/py_clone.py
# Clone GitHub repo to temp directory
import git
import tempfile
import os
import json
import sys

def clone_repo(url):
    """
    Clone a GitHub repository to a temporary directory.
    Returns: {"name": repo_name, "path": temp_dir_path}
    """
    try:
        # Create temp directory
        temp_dir = tempfile.mkdtemp(prefix="codegenius_")
        repo_name = url.rstrip("/").split("/")[-1].removesuffix(".git")
        repo_path = os.path.join(temp_dir, repo_name)

        # Shallow clone (depth=1) for speed
        git.Repo.clone_from(url, repo_path, depth=1)

        return {"name": repo_name, "path": repo_path}
    except Exception as e:
        return {"error": f"Clone failed: {str(e)}"}

# For py_exec() in Jac
if __name__ == "__main__":
    input_data = json.loads(sys.argv[1]) if len(sys.argv) > 1 else {}
    print(json.dumps(clone_repo(input_data.get("url", ""))))