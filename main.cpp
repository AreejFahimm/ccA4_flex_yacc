#include "ast.hpp"
#include <cstdio>
#include <cstring>

// Declared in parser.y 
extern int  yyparse();
extern ASTNode* ast_root;

int main(int argc, char* argv[]) {
    bool pretty    = false;
    bool print_ast_flag = false;

    for (int i = 1; i < argc; ++i) {
        if (strcmp(argv[i], "--pretty") == 0) pretty    = true;
        if (strcmp(argv[i], "--ast")    == 0) print_ast_flag = true;
    }

    // Parse stdin; on error yyerror() calls exit(1)
    yyparse();

    if (!ast_root) {
        fprintf(stderr, "Error: empty input\n");
        return 1;
    }

    // Bonus: print AST to stderr
    if (print_ast_flag) {
        fprintf(stderr, "\n── AST ──────────────────────────────────────\n");
        print_ast(ast_root);
        fprintf(stderr, "─────────────────────────────────────────────\n\n");
    }

    // Generate XML to stdout
    ast_to_xml(ast_root, stdout, pretty);

    delete ast_root;
    return 0;
}
