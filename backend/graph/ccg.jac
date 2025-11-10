# backend/graph/ccg.jac
node module {
    has name: str;
    has path: str;
    has analyzed: bool = false;
}

node function {
    has name: str;
    has params: list;
    has returns: str;
    has docstring: str;
}

node class {
    has name: str;
    has docstring: str;
}

edge imports { has alias: str; }
edge calls;
edge defines;
edge belongs_to;
edge contains;