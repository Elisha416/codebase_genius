# backend/agents/doc_genie.jac
import:py os;

walker doc_genie {
    has repo_node: node;

    can generate with `repo entry {
        md = f"# {repo_node.name} Documentation\n\n";
        md += f"## Overview\n{repo_node.readme_summary}\n\n---\n";
        md += "## Installation\n```bash\ngit clone {repo_node.url}\ncd {repo_node.name}\npip install -r requirements.txt\n```\n\n---\n";

        md += "## API Reference\n\n";
        for mod in repo_node --> node::module:
            if (!mod.analyzed): continue;
            md += f"### Module: `{mod.name}`\n_Path: {mod.path}_\n\n";
            for cls in mod --> node::class:
                md += f"#### Class `{cls.name}`\n";
                if (cls.docstring): md += f"```python\n{cls.docstring.strip()}\n```\n";
            for f in mod --> node::function with !(--> node::class):
                sig = f.name + "(" + ", ".join(f.params) + ")";
                md += f"- **`{sig}`**" + (f.returns ? f" → `{f.returns}`" : "") + "\n";
                if (f.docstring): md += f"  > {f.docstring.splitlines()[0]}\n";

        # Mermaid Diagram
        mermaid = "## Architecture Diagram\n\n```mermaid\ngraph TD\n";
        root_func = find node::function(name="main") or find node::function(name="run");
        if (root_func):
            visited = {}; queue = [(root_func, 0)];
            while (queue):
                curr, depth = queue.pop(0);
                if (depth > 2 or curr.name in visited): continue;
                visited[curr.name] = true;
                for callee in curr --> node::function:
                    mermaid += f"    {curr.name} --> {callee.name}\n";
                    queue.append((callee, depth + 1));
            mermaid += "```\n\n*Call graph centered on `" + root_func.name + "`.*\n";
        else:
            mermaid += "    No entry point found.\n```\n";
        md += mermaid;

        output_dir = f"outputs/{repo_node.name}";
        os.makedirs(output_dir, exist_ok=True);
        output_path = f"{output_dir}/docs.md";
        open(output_path, "w").write(md);

        repo_node.final_md = md;
        repo_node.output_path = output_path;
        repo_node.status = "completed";

        report {"status": "success", "output_path": output_path};
    }
}