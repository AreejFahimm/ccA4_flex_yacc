%{
/*
 * parser.y - Bison parser for JSON to XML translator
 * Builds an AST during parsing.
 */

#include "ast.hpp"
#include <cstdio>
#include <cstdlib>
#include <cstring>

// Forward declarations from the lexer
extern int  yylex();
extern int  yylineno;
extern int  yycolumn;
extern char* yytext;

// The root of the AST (set after successful parse)
ASTNode* ast_root = nullptr;

// Bison error handler – prints line and column info
void yyerror(const char* msg) {
    fprintf(stderr, "Error: %s at line %d, column %d (near '%s')\n",
            msg, yylineno, yycolumn, yytext);
    exit(1);
}
%}

/* ── Location tracking (for column-level error reporting) ─────────────────── */
%locations

/* ── Value types ─────────────────────────────────────────────────────────── */
%union {
    char*    str_val;   /* raw C-string (from lexer) */
    ASTNode* node;      /* AST node pointer          */
}

/* ── Tokens ──────────────────────────────────────────────────────────────── */
%token LBRACE RBRACE LBRACKET RBRACKET COLON COMMA
%token <str_val> TOK_STRING TOK_NUMBER TOK_TRUE TOK_FALSE
%token TOK_NULL

/* ── Non-terminal types ──────────────────────────────────────────────────── */
%type <node> value object array members member elements element

/* ── Start rule ──────────────────────────────────────────────────────────── */
%start json

%%

/* ────────────────────────────────────────────────────────────────────────── */
/*  Top-level JSON value (must be an object per most real-world usage;        */
/*  we still accept any value for generality, wrapping it in root).           */
/* ────────────────────────────────────────────────────────────────────────── */
json
    : value {
        // Wrap whatever the top-level value is in a root OBJECT node
        ASTNode* root = new ASTNode(NodeType::OBJECT, "root");
        if ($1->type == NodeType::OBJECT) {
            // Promote object members directly under root
            for (auto* child : $1->children)
                root->addChild(child);
            $1->children.clear();
            delete $1;
        } else {
            // Non-object root: put it as a single child named "value"
            $1->key = "value";
            root->addChild($1);
        }
        ast_root = root;
      }
    ;

value
    : object    { $$ = $1; }
    | array     { $$ = $1; }
    | TOK_STRING {
        $$ = new ASTNode(NodeType::STRING, "", std::string($1));
        free($1);
      }
    | TOK_NUMBER {
        $$ = new ASTNode(NodeType::NUMBER, "", std::string($1));
        free($1);
      }
    | TOK_TRUE {
        $$ = new ASTNode(NodeType::BOOL, "", std::string($1));
        free($1);
      }
    | TOK_FALSE {
        $$ = new ASTNode(NodeType::BOOL, "", std::string($1));
        free($1);
      }
    | TOK_NULL {
        $$ = new ASTNode(NodeType::NULL_NODE);
      }
    ;

/* ── Object ──────────────────────────────────────────────────────────────── */
object
    : LBRACE RBRACE {
        $$ = new ASTNode(NodeType::OBJECT);
      }
    | LBRACE members RBRACE {
        $$ = $2;
      }
    ;

members
    : member {
        ASTNode* obj = new ASTNode(NodeType::OBJECT);
        obj->addChild($1);
        $$ = obj;
      }
    | members COMMA member {
        $1->addChild($3);
        $$ = $1;
      }
    ;

member
    : TOK_STRING COLON value {
        $3->key = std::string($1);
        free($1);
        $$ = $3;
      }
    ;

/* ── Array ───────────────────────────────────────────────────────────────── */
array
    : LBRACKET RBRACKET {
        $$ = new ASTNode(NodeType::ARRAY);
      }
    | LBRACKET elements RBRACKET {
        $$ = $2;
      }
    ;

elements
    : element {
        ASTNode* arr = new ASTNode(NodeType::ARRAY);
        arr->addChild($1);
        $$ = arr;
      }
    | elements COMMA element {
        $1->addChild($3);
        $$ = $1;
      }
    ;

element
    : value { $$ = $1; }
    ;

%%
